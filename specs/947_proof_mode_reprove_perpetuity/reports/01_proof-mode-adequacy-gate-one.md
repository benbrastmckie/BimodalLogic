# Research Report: Task #947

**Task**: 947 - proof_mode_reprove_perpetuity (M3, gate one: first fragment sweep)
**Started**: 2026-11-28T20:59:40Z
**Completed**: 2026-11-28T21:25:00Z
**Effort**: large (the gate needs two prerequisite repairs before a single entry can be landed)
**Dependencies**: 946 `proof_mode_always_sometimes_scopes` (completed), 955 `proof_mode_close_leaves_with_automation` (completed), 961 `proof_mode_axiom_audit_and_cost_baseline` (completed), 1001 `remeasure_proof_mode_cost_baseline` (completed), M18 library layout and registry (implemented, no record). Concurrent sibling: 1002 `proof_mode_views_tier_error_coverage` (implementing).
**Sources/Inputs**:
- `records/proof-mode.md` (M2, M3, M16, M17, M18, `## Gates`, `## Lanes`)
- `records/theorem-library.md` (`## Evaluating the proof mode`, `## Diagnostics`, `## Layout`)
- `records/proof-mode-architecture.md` (`## Where the work sits`, `## Owed by the views tier`)
- `BimodalLib/INDEX.md`, `BimodalLib/Registry.lean`, `BimodalLib/Pairing.lean`, `BimodalLib/Diagnostics/{Record,Emit,Size}.lean`
- `docs/reference/diagnostics.md`, `docs/development/proof-mode-cost-baseline.md`
- `FormalSystem/Theorems/Perpetuity/{Helpers,Principles,MonotonicityDuality}.lean`
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`
- `scripts/{proof-mode-cost-baseline.sh,verify-all.sh,library-index.sh,readme-lint.sh,check-module-invariants.sh}`, `.github/workflows/ci.yml`, `lakefile.toml`
- Nine compiled probes run through `lean_run_code`, and one run of `scripts/proof-mode-cost-baseline.sh`
**Artifacts**: - `specs/947_proof_mode_reprove_perpetuity/reports/01_proof-mode-adequacy-gate-one.md`
**Standards**: report-format.md, subagent-return.md

Measured at HEAD `554c035d4`.

## Executive Summary

- **The gate cannot land a leaf-automation script today, and that is a measured blocker, not a
  risk.** `BimodalLib/Pairing.lean`'s `reprove` command calls `addAndCompile` on both the script
  declaration and its `ReproofEntry` row, so it cannot accept a `noncomputable` term. The leaf
  closer `lclose` routes through `tautologyDerivableFc'`, which sits inside an explicitly
  `noncomputable section` in `FormalSystem/Metalogic/Decidability/Propositional/Kalmar.lean:42`
  because the deduction theorem it rests on is built on `Classical.propDecidable`. Every
  leaf-automation script is therefore rejected at compile time — including when the closer is
  moved into a separate `noncomputable def` and handed to `reprove`. Gate one's two hard
  dependencies are exactly the leaf closer (M2) and the pairing command (M18), and the two do
  not compose.
- **The cost baseline the report must quote is already stale at the starting commit.** Running
  `scripts/proof-mode-cost-baseline.sh` exits 3: pin `dc5939dfd`, current measured-surface head
  `c49884d8c` (`task 946 phase 7`). The sequencing clause that put `remeasure_proof_mode_cost_baseline`
  first has been overtaken by task 946, which landed afterwards on the same day and moved the
  surface again. A second re-measure is part of this task, not a finished prerequisite.
- **`reprove` does not enforce the gate's central constraint.** `reprove X as Y := X` — citing the
  reference proof verbatim — compiles with no error and no warning. A used-constant check over the
  script's elaborated value does separate the two cases cleanly (measured: honest script 7
  constants, reference absent; citing script 2 constants, reference present), so the constraint is
  mechanizable but is not mechanized.
- **Every gate record keys as `unregistered`.** `fragmentOf`/`statementIdOf` in
  `BimodalLib/Diagnostics/Emit.lean:241,260` read the `register_theorem` row, which a
  `reprove`-created declaration does not have (its row is `BimodalLib.Reproofs.Y`, an
  `ReproofEntry`). Measured records carry `"statement":"unregistered:Probe.pmP1"`,
  `"fragment":"unregistered"`, `"statement_fragment":"unregistered"`. The records record's
  "aggregates are by fragment and frame class" is unreachable for the sweep without an emitter
  change — and that change is itself inside the cost baseline's measured surface.
- **The selection pool is 85 entries, and 24 of them (28%) have term-mode reference proofs** —
  zero tactic invocations in the schema's own unit — among them `perpetuity5`, one of the six
  principles the description requires. A `hand_proof_length` of 0 emits `length_ratio: null`
  with `reference_kind: "hand"`, which is indistinguishable in that field from a
  tableau-extracted reference and silently drops the entry from the majority count.
  `CompareRecord.lengthRatioWellFormed` exists (`Record.lean:456`) and has no call site.
- **Recommended approach**: a four-phase plan whose first two phases are repairs, not
  measurement — re-pin the baseline, then fix `reprove` for `noncomputable` terms and teach the
  emitters the reprove row — followed by the fixed selection and the sweep. Do not attempt the
  selection first: 41 of the 85 pool entries are Boolean-fragment one-tactic `lclose` wins, so a
  selection fixed before the repair would be a selection whose majority cannot be landed.

## Context & Scope

What was researched: whether gate one as revised can be executed against the tree as it stands,
and what the plan must fix before any script is written. Specifically — the selection pool the
revised description names; the mechanics of the pairing command that must elaborate each script
against its registered statement; the diagnostic record schema the attempts must be recorded in;
the cost baseline the report must quote; the in-scope/out-of-scope rule partition the description
calls "the allow-list, and the plan must fix it"; the location and wiring a new
`BimodalLib/ProofMode/<Fragment>/` tree needs; and the gates a change in that territory trips.

Constraints respected: this is research, so nothing outside `specs/947_*/` was written. Nine
compiled probes were run through the language server (`lean_run_code`), which needs no Lake lock;
one guarded `lake env lean` attempt was abandoned after it blocked for ~13 minutes on the shared
`.lake/build-guard.lock` while sibling task 1002 was verifying, and was replaced by the
server-based route. No file in task 1002's declared `file_scope` was touched or needed.

Out of scope here: the verdict itself. This report does not pre-empt GO or RE-PLAN; it establishes
what has to be true before the verdict can be computed from anything.

## Findings

### Codebase Patterns

**The selection pool, counted from the library rather than assumed.** The revised description
fixes the fragments as `Boolean`, `ModalBoolean`, and the Perpetuity section of
`ModalTemporalBoolean`. Read off `BimodalLib/INDEX.md`'s per-fragment tables:

| Fragment | Registered entries | In gate-one scope |
|---|---:|---:|
| `Boolean`, Base | 41 | 41 |
| `ModalBoolean`, Base | 30 | 30 |
| `ModalTemporalBoolean`, Base | 29 | 14 (the `FormalSystem.Theorems.Perpetuity.*` rows) |
| `TemporalBoolean` (Base/Dense/ZTime/RTime) | 116 | 0 |

**Pool = 85.** The 14 in-scope Perpetuity rows are `boxDiamondToFutureBoxDiamond`,
`boxDiamondToPastBoxDiamond`, `boxToBoxPast`, `boxToFuture`, `boxToPast`, `bridge1`, `bridge2`,
`perpetuity1`…`perpetuity6`, `persistence`. The six principles P1–P6 are registered entries under
their own names, so the description's "the six principles P1-P6 included" is directly satisfiable.
A further six Perpetuity declarations are filed at `ModalBoolean` (`boxToPresent`, `diamond4`,
`mbDiamond`, `modal5`, `modalDualityNeg`, `modalDualityNegRev`) and are in scope through that
fragment.

**Ten Perpetuity supporting lemmas are registered at `TemporalBoolean`, outside the gate's
declared fragments**: `alwaysDne`, `alwaysDni`, `alwaysToFuture`, `alwaysToPast`,
`alwaysToPresent`, `futureKDist`, `pastKDistFromFuture`, `pastPresentFutureToAlways`,
`temporalDualityNeg`, `temporalDualityNegRev`. Their statements name no modal operator, so
`profileF` files them at `TemporalBoolean`; they belong to gate two (M5,
`proof_mode_reprove_temporal_slice`), not here.

**The original description's corpus is largely unregistrable, and the revision is right to
supersede it.** The lemmas it names — `boxConjIntro*`, `alwaysMono`, `boxMono`, `boxDne`,
`contraposition`, `doubleContrapose`, the `applyAxiom*` helpers — take a derivation among their
premises, so `register_theorem` classifies them as rules, not closed derivations, and the
registry's row type cannot hold them. The build's own census, printed by
`BimodalLib/Theorems/Complete.lean:36`, quantifies this: *"221 closed derivations, 221 of them
registered; 85 context-form derivations and 61 rules, which are not registered"*. 146
derivation-typed constants under `FormalSystem/Theorems/` are outside the measurable corpus by
the registry's type, and the rule-shaped half of the Perpetuity directory is among them. The gate
measures closed statements only.

**The pairing command's actual contract** (`BimodalLib/Pairing.lean:48-85`). Syntax:
`reprove X as Y := t`. It refuses when `X` has no registry row; it refuses a redeclaration; it
elaborates `t` against `(← getConstInfo n).type` — the *original declaration's* type, binders and
all; it refuses unresolved metavariables; and it then builds a second constant
`BimodalLib.Reproofs.Y` of type `ReproofEntry`. Both constants go in through `addAndCompile`.

Measured consequence for script shape: the goal handed to a tactic script is the whole pi type.
For `perpetuity2` the probe printed `⊢ {fc : FrameClass} → (φ : Formula) → ⊢[fc] (▽φ).imp φ.diamond`.
Every script therefore opens with a Lean-level `intro fc φ` before any proof-mode tactic.

**The existing P1–P6 scripts prove the context form, not the registered statement.**
`Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean:183-260` carries six
scripts, each as `example : [A.box] ⊢[fc] A.always := by lstart hb; …` — the deduction form. The
registered statements are the closed implications (`⊢[fc] φ.box.imp (△φ)`). The conversion is
mechanical but real: an extra `lintro` replaces `lstart`'s naming of a context hypothesis. Both
conversions I tested compile through `reprove`:

```lean
reprove FormalSystem.Theorems.Perpetuity.perpetuity1 as pmP1 := by
  intro fc A
  lintro hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk          -- 4 invocations, elaborates clean
```

`perpetuity3` converts the same way in 5. So the acceptance scripts are a genuine head start, but
they are not the gate's scripts and their recorded figures are not the gate's figures.

**That test module also already carries a length table**, measured by task 946:

| Principle | Script | Reference body | Reference closure |
|---|---:|---:|---|
| `perpetuity1` | 3 | 38 | — |
| `perpetuity2` | 5 | 28 | + `perpetuity1` 38 |
| `perpetuity3` | 4 | 30 | + `boxToBoxPast` 22 |
| `perpetuity4` | 8 | 56 | + `perpetuity3` 30 |
| `perpetuity5` | 13 | 5 | + `persistence` 115 + `perpetuity4` 56 |
| `perpetuity6` | 43 (29 tactic) | 97 | ~573 across `Perpetuity/` |

It records honestly that `perpetuity5` is the one row where the script is longer than the
reference *body* while being far shorter than its *closure* (13 against 176). That is the gate's
most consequential open methodological question — see Decisions.

**The rule partition the description calls "the allow-list".** The current tree:

| Module | Lines | Disposition for the gate |
|---|---:|---|
| `Automation/ProofMode/Boolean.lean` | 254 | IN — `lstart`, `lintro`, `lexact`, `lapply`, `lsplit`, `lhave`, `lcases`, `lleft`, `lright` |
| `Automation/ProofMode/Modal.lean` | 340 | IN — `lmodal_intro` (plain and `keeping`), `lmodal_use`, `lmodal_cases`, `ltemporal_intro` |
| `Automation/ProofMode/Close.lean` | 106 | IN — `lclose`, the leaf closer |
| `Automation/ProofMode/Carrying.lean` | 133 | MIXED — the carrying table is what P1–P6 rest on, and it arrived with the contributed temporal work |
| `Automation/ProofMode/Temporal.lean` | 597 | MIXED — `ltemporal_intro keeping`, `ltemporal_cases`, `ladvance`, `ltemporal_use`, `luntil`/`lsince` |
| `Automation/ProofMode/TemporalBoolean.lean` | 171 | OUT — the four `lprogress` forms |
| `Automation/ProofMode/TemporalZTime.lean` | 215 | OUT — `luntil expand/contract`, `lsince expand/contract`, `lstep`, `linvariant`, `linduction` |
| `Automation/ProofMode/Rewriting.lean` | 555 | OUT — `lrewrite` (M17) |
| `Automation/ProofMode/Simplification.lean` | 166 | OUT — `lsimp only` (M17) |
| `Automation/ProofMode/{Meta,ModalBoolean,RuleRegistry}.lean` | 201/21/65 | infrastructure, no user tactic |
| `Tactic/FormulaViews.lean` + `TemporalFormulaViews.lean` | 225 + 85 | IN — the views tier, `lunfold`/`lfold` |

**The description's own file-level figures for this allow-list cannot be re-derived, because two
of the files it names no longer exist.** `FormalSystem/Automation/ProofMode/Basic.lean` and
`Discrete.lean` were renamed into the family names by commit `a69c86ab4` ("task 960 phase 3:
tactic modules into family names"), and `FormalSystem/Theorems/ProofMode/TemporalComposition/` was
flattened away by `6c1b0fb31` ("task 960 phase 7"). The allow-list must be rebuilt per
declaration against the family modules, not transcribed from the description's per-file insertion
counts. `records/proof-mode.md`'s own `## Where it stands` block is stale in the same way: it
attributes `lstart`…`lright` to "Basic" and `lstep`/`linvariant`/`linduction` to "Discrete", and
its line counts (elaborators 2,539; `Tactic/` 720) measure 2,824 and 868 today.

**The views tier is in scope and the rewriting tactics next door are not**, exactly as the
description warns. `FormalSystem/Tactic/FormulaViews.lean` is also in sibling task 1002's declared
`file_scope`, so the gate must report views-tier usage without editing that file.

### External Resources

No Mathlib search was needed: every declaration, command and gate this task turns on is local.
`lean_local_search` was not consulted; the authoritative inventories are the generated
`BimodalLib/INDEX.md` and the `syntax (name := …)` declarations in the three tactic directories,
both read directly.

**The diagnostics schema is a near-exact fit and needs no design work.**
`docs/reference/diagnostics.md` and `BimodalLib/Diagnostics/{Record,Emit}.lean` already implement:
the four outcomes (`closed_by_rules`, `closed_with_leaf_automation`, `closed_with_term_escape`,
`not_closed`) and the six failure classes (`missing_rule`, `missing_tactic`,
`automation_too_weak`, `script_too_awkward`, `too_slow`, `defect_in_mode`) as closed string enums
with eight pinned `throwError` messages; a `reprove` stage carrying outcome, failure class,
tactic count, distinct tactics, escape size, heartbeats, wall-clock, term size, derivation size
and height, and the axiom set; and a `compare` stage carrying `script_length`,
`hand_proof_length`, `length_ratio`, `reference_kind` (`hand` | `extracted`), both derivation
sizes and both fragments. The `length_ratio`-null-when-`extracted` rule implements the
description's clause 4 directly. Both emitters work: a probe ran
`#reprove_record … in reprove … := by <script>` followed by `#compare_record` and got two
well-formed records.

Two usage facts worth carrying into the plan. The `failure` argument takes a **string literal**
(`failure "none"`); the bare `none` the reference page's prose suggests is a parse error
("unexpected identifier; expected string literal"). And `tactic_count` is the supplied list's
length while `distinct_tactics` is that list deduplicated in first-use order — verified by
supplying a list with repeats and reading back `tactic_count: 7`, `distinct_tactics` of 5.

**What the cost baseline supplies, and what it does not.**
`docs/development/proof-mode-cost-baseline.md` states its own limits, under
*"What this section does not supply to an adequacy gate"*:

> A gate asking whether proof-mode scripts are shorter than hand proofs *in aggregate* and *for a
> clear majority of entries*, with *no entry needing a term-mode escape longer than its hand
> proof*, cannot be settled from this page. […] there is exactly **one** script-against-hand-proof
> comparison in the whole dataset […] the corpus contains **three** scripts closed with a
> term-mode escape, of escape sizes 1, 3 and 1 nodes. The dataset records each escape's own size
> and **no hand-proof length for any of them** […] the 48 measured scripts are 48 of 109 positive
> acceptance scripts.

So the figures the gate may legitimately quote are the **cost** laws — term size exactly
`5n² + 17n + 41` for the `lintro` ladder at `n = 2..16` with zero residual, heartbeats linear at
~10.9 per level, `+346` term nodes per nested rewrite scope, and the per-tier table — and the
page's own conclusion that "on cost grounds the mode is usable on long scripts and no rule change
is called for". The entire length-comparison dataset the verdict rests on must be produced by
this task. Nothing is inherited.

**One-command re-runnability has a working precedent.**
`scripts/proof-mode-cost-baseline.sh` (340 lines) is the shape to copy: a measured-surface pin
checked *before* anything is measured, a single `lake env lean` over a tracked probe under
`specs/evidence/`, records collected to `data/*.jsonl` with a `_metadata.json` sidecar whose
`fields` array is parsed out of the reference page (so page and sidecar cannot drift), stamps
injected by `-Ddiagnostics.commit=…`, a `--json` mode that zeroes the two timing fields for a
byte-stable determinism contract, the shared `.lake/build-guard.lock` held to exit, and exit
codes 0/1/2/3.

### Recommendations

Each recommendation below carries exactly one verification tag.

1. **Phase 1 must re-pin the cost baseline before the report quotes it.** Run
   `scripts/proof-mode-cost-baseline.sh --pin <surface head> --stamp-commit <same sha>
   --stamp-date <date>` and update the document's provenance block, per that document's own
   three-step procedure.
   [VERIFIED: FAIL — ran `bash scripts/proof-mode-cost-baseline.sh`; exit 3, "STALE BASELINE",
   pinned `dc5939dfd518c2fa526fe51f241e9cb8f3521e37` against current measured-surface head
   `c49884d8c1deb9befc0c119bf16e905664ae3dd1`, "Nothing was measured". The prerequisite task 1001
   was overtaken by task 946 on the same day. Revised to: treat the re-pin as this task's own
   first phase rather than as a satisfied dependency, and re-pin a second time at the end if any
   later phase touches the surface — which recommendation 3 does.]

2. **Fix `BimodalLib/Pairing.lean` to admit a `noncomputable` term, at both of its two
   declaration sites, before any script is written.** Add a `noncomputable` modifier to the
   `reprove` syntax (or detect the condition and route through `addDecl` without compilation) for
   the script constant *and* for the `BimodalLib.Reproofs.Y` row.
   [VERIFIED: FAIL for the unmodified command — `reprove FormalSystem.Theorems.Propositional.em
   as pmEm := by intro fc A; lstart; lclose` fails with "failed to compile definition, consider
   marking it as 'noncomputable' because it depends on
   'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is
   'noncomputable'", plus a second cascade error on the pairing row. A control
   `noncomputable def emByCloser … := by lstart; lclose` compiles clean, so the closer is sound
   and the pairing command is what refuses it. The obvious workaround also fails:
   `reprove … as pmEmViaHelper := emHelper` against a `noncomputable def emHelper` reproduces both
   errors. The noncomputability is intrinsic —
   `FormalSystem/Metalogic/Decidability/Propositional/Kalmar.lean:42` opens a
   `noncomputable section` and its own docstring at lines 29-31 records that `deductionTheorem` is
   noncomputable because it is built on `Classical.propDecidable`. Revised to: the plan's phase 2
   is this repair, and the selection may not be fixed before it, because all five Boolean-fragment
   statements I tested (`(A ∧ B) → A`, Peirce, De Morgan, `A → ¬¬A`, flip) close by `lclose` alone
   and so would all be unlandable.]

3. **Teach `fragmentOf` and `statementIdOf` in `BimodalLib/Diagnostics/Emit.lean` to resolve a
   reprove row**, falling back to the paired `TheoremEntry`'s fragment and registry key when
   `reproofPrefix ++ declName` exists.
   [VERIFIED: FAIL for the unmodified emitters — a `#reprove_record` over a `reprove`-created
   `pmP1` emitted `"statement":"unregistered:Probe.pmP1"`, `"fragment":"unregistered"`, and the
   matching `#compare_record` emitted `"statement_fragment":"unregistered"` with
   `"proof_fragment":"ModalTemporalBoolean"` read off the reference. `Emit.lean:241-264` reads
   `BimodalLib.rowName declName`, which a reprove'd declaration does not have. Revised to: make
   the change, and note it lands inside the cost baseline's measured surface
   (`scripts/proof-mode-cost-baseline.sh`'s `SURFACE` array names `BimodalLib/Diagnostics`), so
   the baseline must be re-pinned *after* it, not only before — which is why recommendation 1 ends
   with a second re-pin.]

4. **Add a mechanical no-citation gate over `BimodalLib/ProofMode/`**, landing it in a
   `BimodalLib/ProofMode/Complete.lean` aggregator: for each script, assert that its elaborated
   value's used-constant set contains neither the reference declaration nor any declaration under
   `FormalSystem.Theorems.Perpetuity` that restates it. `BimodalLib/Countermodels/Complete.lean`
   is the precedent — it imports every entry module and is where "the build invariants over the
   whole set run", which is exactly this check's shape.
   [VERIFIED: PASS — a `run_cmd` over `(← getEnv).find? script |>.value!.getUsedConstants`
   reported `Probe.honest: cites reference = false, 7 constants used` for a genuine script and
   `Probe.citing: cites reference = true, 2 constants used` for `reprove X as Y := X`. The check
   separates the two cases. It is needed because `reprove X as Y := X` compiles with no error and
   no warning — the pairing command enforces the statement's type and nothing about the proof's
   provenance — and the reference proof is unavoidably in scope, since `reprove` requires `X`'s
   registry row and the row's module imports `FormalSystem`.]

5. **Fix the length unit and the hand-proof-length measurement in the plan, mechanically, and
   guard the zero case.** Define `script_length` and `hand_proof_length` in one unit, derive both
   from Lean's own syntax rather than by hand, and give `CompareRecord.lengthRatioWellFormed` a
   call site at the emitter so a `hand` reference with length 0 is a `throwError` rather than a
   silent null.
   [VERIFIED: FAIL for both the hand-supplied route and the naive-textual route —
   (a) `#compare_record pmIdentity FormalSystem.Theorems.Combinators.identity kind "hand"
   lengths 3 0` emitted `"length_ratio":null` with `"reference_kind":"hand"`, violating the
   documented rule "null exactly when `reference_kind` is `extracted`";
   `Record.lean:456`'s `lengthRatioWellFormed` is defined and never called, and
   `lengthRatioMilliOf` (`Record.lean:460`) returns `none` on a zero denominator.
   (b) The hazard is sized, not hypothetical: of the 85 pool entries, **24 have term-mode
   reference proofs** — zero tactic invocations — among them `perpetuity5`, a required member.
   (c) `tactic_count`, `distinct_tactics`, `script_length` and `hand_proof_length` are all
   *caller-supplied*, per `docs/reference/diagnostics.md`'s "What is derived and what is supplied";
   my probe supplied 7 tactics for a script with 8 proof-mode invocations and the record was
   accepted.
   (d) A prototype regex/line counter over the P1–P6 references returned 4, 2, 5, 15, 1 and 8
   steps — `perpetuity2` scoring 2 over a 14-line body, and `perpetuity6` truncated by a
   docstring boundary — so a textual counter is not trustworthy.
   Revised to: count the script side inside `#reprove_record`, which already holds the wrapped
   command's `Syntax`, by traversing its tactic-category nodes; count the hand side by re-parsing
   the reference's declaration range with `Lean.Parser.runParserCategory`; and treat a term-mode
   reference as a measured zero that the emitter must refuse rather than quietly null.]

6. **Keep the selection small and reason-led, and cap the Boolean share.** Roughly 12–18 entries:
   a handful of Boolean entries chosen for distinct closer behaviour, the `ModalBoolean` S5
   entries that exercise `lmodal_intro`/`lmodal_use`/`lmodal_cases`, the views-tier rows, and the
   14 in-scope Perpetuity entries with P1–P6 among them.
   [VERIFIED: PASS — the constraint this answers is measured: all five representative Boolean
   statements closed by `lclose` alone, one tactic each, against hand proofs of 5 to 35 lines. A
   selection weighted toward the 41 Boolean entries would make GO near-automatic on the strength
   of the closer while exercising no scope rule, which the description's own "must not include an
   entry that repeats a measurement already taken" rule forbids.]

7. **Scope the `TemporalBoolean`-filed Perpetuity lemmas out explicitly, in the report's own
   words, and route them to gate two.** Name all ten, say they are Perpetuity-directory
   declarations whose statements name no modal operator and are therefore filed outside this
   gate's fragments, and record them as gate two's (M5) inheritance.
   [No compiled gate applicable — this is a scope statement about which fragment table an entry
   appears in, read off `BimodalLib/INDEX.md`; no predicate in the codebase accepts or rejects it.]

8. **Model the sweep command on `scripts/proof-mode-cost-baseline.sh` and give it its own dataset
   path and its own measured-surface pin**, writing to `data/proof-mode-adequacy-sweep.jsonl`
   rather than into `data/proof-mode-diagnostics.jsonl`.
   [No compiled gate applicable — a new script's interface is not decided by any existing
   predicate. The precedent's own contract (pin-before-measure, `--json` determinism, the shared
   lock, exit codes 0/1/2/3) is the thing to copy, and the separate dataset path is required
   because the baseline script's collector asserts its own key set against
   `docs/reference/diagnostics.md` in both directions and would fail on foreign records.]

   One thing *not* to copy, measured: the baseline's own probe is unguarded.
   `scripts/check-evidence-probes.sh`'s `WIRED` array holds 67 entries and
   `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` is not among them, and the baseline
   script is not one of `verify-all.sh`'s twelve checks — so that probe is exercised by nothing
   automatic, and right now by nothing at all, since the script refuses to run while the pin is
   stale. A sweep probe placed under `specs/evidence/` should be added to `WIRED` in the same
   phase that creates it.

## Decisions

- **The corpus is the 85 registered entries of the three in-scope fragments, not the Perpetuity
  directory.** The revised description supersedes the original corpus, and the registry's row type
  independently forecloses the original one: 61 rules and 85 context-form derivations under
  `FormalSystem/Theorems/` are unregistrable by construction, and the Perpetuity helpers the
  original description named are among them.
- **The gate's two length measures collapse to one, and it is the schema's.** The original
  description asked for "non-blank proof lines *and* tactic/term-step count"; the revision defers
  records to the implemented schema, which carries a single `script_length`/`hand_proof_length`
  pair "in tactic invocations". Non-blank lines is in any case not a well-defined measure without
  a pinned script: my own two passes over the Perpetuity directory, differing only in how a
  following declaration's docstring is attributed, gave `boxDne` 35 lines and 11 lines
  respectively. The plan fixes one unit and computes it mechanically.
- **Hand-proof length is the declaration's own body, not its closure — and the closure is
  reported beside it as a separately labelled second figure.** Counting a reference's closure
  while not counting the mode's own rule closure on the script side is incoherent, so body-only
  is the symmetric choice. This is recorded as a decision because the verdict is sensitive to it:
  on body-only, `perpetuity5` is a measured loss (13 against 5); on closure-inclusive it is a
  large win (13 against 176). Task 946 reported both, and the gate report must too.
- **Research resolves the `TemporalBoolean` scope question rather than escalating it.** The
  description fixes the fragments explicitly, and the ten affected lemmas have a named destination
  (M5). No user judgment is required.
- **No user decision is recorded on `.return-meta.json`.** Every ambiguity found is resolvable
  from the records and the measurements, and the two blockers are repairs with a clear shape
  rather than preferences. The verdict itself — GO or RE-PLAN — is the thing the user will be
  asked about, and that belongs to the implementation phase, not here.

## Risks & Mitigations

- **Risk: the plan is written as "fix the selection, then sweep" and the sweep then cannot land
  its majority.** 41 of 85 pool entries are leaf-automation closes, which `reprove` rejects.
  *Mitigation*: order the repair before the selection; make the phase-2 exit criterion a landed
  `closed_with_leaf_automation` script under `BimodalLib/ProofMode/Boolean/`.
- **Risk: the report quotes baseline figures nobody measured.** The pin is stale now and will go
  stale again the moment recommendation 3 edits `BimodalLib/Diagnostics/Emit.lean`.
  *Mitigation*: two re-pins, one before the quote and one after the last surface-touching phase,
  each following the document's own three-step procedure with the surface head (not repository
  HEAD) in both commit positions.
- **Risk: `library-index.sh --check` is already red, and the task gets blamed for it.** Verified:
  the tree carries 227 `register_theorem` lines (40 + 6 + 25 + 29 + 109 + 1 + 1 + 16) and
  `BimodalLib/Theorems/Complete.lean:38` reports "227 registered theorems", while the committed
  `BimodalLib/INDEX.md` says 216 and was last regenerated at `469477c7c` (09:32) — before
  `3d2a943bd` (12:53) added eleven rows to `BimodalLib/Theorems/TemporalBoolean/Base.lean` without
  regenerating it. *Mitigation*: regenerate `BimodalLib/INDEX.md` in phase 1 and state the
  pre-existing red explicitly, or declare the baseline-relative criterion per `plan-format.md`.
  The eleven new rows are at `TemporalBoolean`, so the gate's selection pool is unaffected in
  content.
- **Risk: a no-op `lstart` fails CI.** `lake build BimodalLib --wfail` is a CI step
  (`.github/workflows/ci.yml:141`), and on a closed registered statement `lstart` with no names
  emits "'lstart' tactic does nothing" from `linter.unusedTactic` — observed on three of my probe
  scripts. *Mitigation*: gate scripts open with `intro fc φ` and go straight to `lintro`; add the
  warning to the sweep script's own acceptance check so it cannot creep back.
- **Risk: a tableau-extracted reference yields no measurement at all for a schematic statement.**
  The records page says that against an extracted reference the record "carries both derivation
  sizes and both fragments instead" — but every pool entry is schematic, and
  `derivation_size`/`derivation_height`/`built_derivation_size`/`reference_derivation_size` are
  null exactly when the statement is schematic. Measured: my `compare` records carried
  `"built_derivation_size":null`, `"reference_derivation_size":null`, `"frame_class":"schematic"`.
  So for a schematic entry with an extracted reference, both the ratio and both sizes are null.
  *Mitigation*: the plan should prefer hand-referenced entries in the selection, and where an
  extracted reference is selected for coverage, say in the report that the entry contributes
  coverage and a missing-rule observation and nothing measurable else — rather than letting a row
  of nulls read as a measurement.
- **Risk: concurrency with sibling task 1002.** It holds `FormalSystem/Tactic/FormulaViews.lean`,
  `Tests/BimodalTest/Automation/ProofModeTest.lean`, root `README.md` and
  `typst/generated/status.typ` in its declared `file_scope`, and its verification runs bare
  `lake env lean` calls that bypass the build guard's lock — I observed one
  (`lake env lean specs/evidence/seam-gluing-ray-product/…`) and abandoned a guarded build that
  had blocked ~13 minutes behind it. *Mitigation*: use `lean_run_code` for probes, re-read any
  shared file immediately before editing, and treat an unexplained build failure outside the
  gate's own territory as possible sibling in-flight work.
- **Risk: the new directory trips the twelve-check gate in ways the plan did not budget.**
  `scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` (verify-all check 5) requires a
  `README.md` in every `.lean`-bearing directory, with a `Last verified` date not older than the
  directory's last commit; `BimodalLib.lean` is hand-maintained (`mk_all --check` covers
  `FormalSystem` only), so each new module needs an explicit import line;
  `check-copyright-headers.sh` and `check-header-attribution.sh` both name `BimodalLib` among
  their roots; and `lint-style`'s long-file limit is 1500 lines (`lakefile.toml`).
  *Mitigation*: enumerate these in the plan's per-phase verification, following the existing
  `BimodalLib/Countermodels/<Fragment>/` precedent, which was read and is exactly: one directory
  per fragment, each with its own `README.md`; one `.lean` file per (fragment, frame class);
  a `BimodalLib/Countermodels/Complete.lean` in the parent that imports every entry module and
  runs the whole set's build invariants; and an explicit import line per module in
  `BimodalLib.lean`.

## Tactic Survey Results

The survey protocol's Mathlib-tactic portfolio (`aesop`, `omega`, `decide`, `norm_num`, `ring`,
`linarith`) does not apply here: the goals are `DerivationTree` constructions, not propositions
over a numeric or algebraic structure, and the mode's own constraint forbids anything semantic
standing in for a derivation. The survey below is over the mode's own tactics, which is the rule
set the gate measures.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| `⊢ A.imp A` (`Combinators.identity`, registered, Boolean) | `intro fc A; lstart; lintro h; lexact h` | success | through `reprove`; `lstart` reported as a no-op by `linter.unusedTactic` |
| `⊢ A.or A.neg` (`Propositional.em`, registered, Boolean) | `lclose` | success as `noncomputable def`, **fails through `reprove`** | compile error: depends on `tautologyDerivableFc'`, which is `noncomputable` |
| `⊢ (A.and B).imp A` (`ConnectDerived.lceImpThm`) | `lclose` | success | one tactic, `noncomputable def` |
| `⊢ ((φ.imp ψ).imp φ).imp φ` (`Propositional.peirceAxiom`) | `lclose` | success | one tactic |
| `⊢ (A.and B).neg.imp (A.neg.or B.neg)` (`Propositional.demorganConjNegForward`) | `lclose` | success | one tactic |
| `⊢ A.imp A.neg.neg` (`Combinators.notNotIntro`) | `lclose` | success | one tactic |
| `⊢ (A.imp (B.imp C)).imp (B.imp (A.imp C))` (`Combinators.theoremFlip`) | `lclose` | success | one tactic |
| `⊢ φ.box.imp (△φ)` (P1, registered, MTB) | `intro fc A; lintro hb; ltemporal_intro always using [] keeping [hb] as hk; lmodal_use hk` | success | 4 invocations, through `reprove`; `(□, △)` carrying row + `generalizedAlwaysK` |
| `⊢ φ.box.imp (△φ).box` (P3, registered, MTB) | `intro fc A; lintro hA; lmodal_intro necessity using [] keeping [hA] as hb; ltemporal_intro always using [] keeping [hb] as hk; lmodal_use hk` | success | 5 invocations, through `reprove`; the `(□, □)` and `(□, △)` rows composing |
| `⊢ (▽φ).diamond.imp φ.diamond` (P4, registered, MTB) | `intro fc A; lintro hd; lintro hbox; lapply hd; lmodal_intro …; lintro hnot; lapply hnot; ltemporal_intro …; lmodal_use hk` | success | 8 invocations, through `reprove`; `term_size` 1087, 178 heartbeats |

`lean_hammer_premise` and `lean_state_search` were not used: the goals are derivation-tree
constructions in a project-local calculus, and the mode's own `lclose` is the premise-finding
tactic for them. `lean_multi_attempt` was not used either — a tactic has to be tested through the
pairing command to answer the gate's question, which `lean_run_code` does and a position-based
attempt does not.

## Context Extension Recommendations

- **Topic**: The pairing command's `addAndCompile` constraint, and which proof-mode tactics are
  `noncomputable`.
  **Gap**: `docs/reference/bimodal-lib.md` documents `reprove` as "a term the kernel has checked,
  and not a naming convention" and says nothing about compilation; nothing anywhere records that
  the leaf closer cannot be landed by it. Any later sweep (M5's temporal slice, M21's stability
  entries) will rediscover this at the same cost.
  **Recommendation**: once recommendation 2 lands, add a paragraph to
  `docs/reference/bimodal-lib.md`'s pairing section naming the `noncomputable` route and the
  tactics that need it, and a line to `records/theorem-library.md`'s `## Evaluating the proof
  mode` saying that a leaf-automation outcome requires it.

- **Topic**: Which record figures are *supplied* rather than *derived*, as a standing caution for
  anyone quoting a diagnostics record.
  **Gap**: `docs/reference/diagnostics.md` has the "What is derived and what is supplied" section,
  which is exactly right, but nothing warns that a *verdict* resting on the supplied half is a
  verdict resting on an assertion. The cost baseline page learned this lesson for itself and wrote
  it down; the schema page has not.
  **Recommendation**: add a short subsection to `docs/reference/diagnostics.md` stating that
  `script_length`, `hand_proof_length`, `tactic_count` and `distinct_tactics` are unchecked
  against the script's own text, and that a gate must mechanize them.

- **Topic**: A per-gate note that `BimodalLib`'s generated index is hand-triggered.
  **Gap**: `BimodalLib/INDEX.md` says "Regenerate it with that script after registering a
  theorem", and the eleven rows added at `3d2a943bd` did not. There is no write-time hook, so the
  red surfaces only at `verify-all`/CI.
  **Recommendation**: record in
  `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md` that a task adding
  `register_theorem` or `reprove` rows owes a `scripts/library-index.sh` run in the same phase.

## Appendix

**Compiled probes run** (all through `lean_run_code`, which uses the running language server and
takes no Lake lock):

1. `#check` on `perpetuity1`/`boxToFuture`; `reprove … as citesReference := <the reference>`;
   `reprove … as goalShape := by trace_state; exact <the reference>` — established the goal shape
   and that a citation compiles.
2. `reprove … as pmIdentity := by intro fc A; lstart; lintro h; lexact h` and
   `reprove … as pmEm := by intro fc A; lstart; lclose` — established the `noncomputable` blocker.
3. `noncomputable def emByCloser … := by lstart; lclose` plus
   `#print axioms Propositional.em` — the control that isolates the blocker to the pairing command.
4. `#reprove_record pmIdentity … in reprove …` and two `#compare_record` calls at
   `lengths 3 2` and `lengths 3 0` — established the `unregistered` keying and the zero-denominator
   null.
5. `run_cmd` over `getUsedConstants` on an honest and a citing script — established the
   no-citation check's feasibility.
6. `reprove … as pmP1`/`pmP3` with converted P1/P3 scripts — established that the acceptance
   scripts convert to the registered closed statements.
7. Five `noncomputable def … := by lclose` over representative Boolean statements — established
   that the Boolean fragment is leaf-automation territory.
8. `#reprove_record pmP1 … in reprove …` + `#compare_record pmP1 … kind "hand" lengths 4 10` —
   the full record pipeline end to end.
9. `#reprove_record pmP4 …` with a repeated-tactic list — established `tactic_count` vs
   `distinct_tactics` semantics.
10. `reprove … as pmEmViaHelper := emHelper` — ruled out the separate-`noncomputable`-def
    workaround.

**Shell measurements**

- `bash scripts/proof-mode-cost-baseline.sh` → exit 3, STALE BASELINE (the only gate script run).
- `git log -1 --format=… -- FormalSystem/Automation/ProofMode FormalSystem/Theorems/ProofMode
  BimodalLib/Diagnostics specs/evidence/proof-mode-cost-baseline/cost-probe.lean` → `c49884d8c`.
- `grep -rh "^register_theorem " --include=*.lean BimodalLib/ | wc -l` → 227, against
  `BimodalLib/INDEX.md`'s 216.
- `git log --oneline --all -- FormalSystem/Automation/ProofMode/{Basic,Discrete}.lean` and
  `… FormalSystem/Theorems/ProofMode/TemporalComposition` → renamed at `a69c86ab4`, flattened at
  `6c1b0fb31`.
- A Python pass over the 85-entry pool classifying each reference declaration's body as term- or
  tactic-mode → 61 tactic, 24 term, 0 unresolved.
- Two Python passes over `FormalSystem/Theorems/Perpetuity/*.lean` measuring "non-blank proof
  lines" under different docstring-attribution rules → figures differing by up to ~3× per
  declaration, which is why the unit is fixed in the plan rather than assumed.

**Documents read in full**: `records/proof-mode.md` (the M2/M3/M16/M17/M18, Gates and Lanes
sections), `records/theorem-library.md`, `records/proof-mode-architecture.md` (`## Where the work
sits`, `## Owed by the views tier`), `docs/reference/diagnostics.md`,
`docs/development/proof-mode-cost-baseline.md`, `BimodalLib/Pairing.lean`,
`docs/user-guide/derivation-proof-mode.md`, `scripts/verify-all.sh`,
`scripts/proof-mode-cost-baseline.sh` (header and surface array), `lakefile.toml`.

**Seed for the missing-rule list** (to be confirmed by the sweep, not asserted here). Two items
`records/proof-mode-architecture.md`'s `## Owed by the views tier` already names with the
measurement that blocks each — positions for the nine argument-linear view rows that have none
(`kPlus`, `kMinus`, `sometimes`, `release`, `trigger`, and TM⁺'s `Will`, `will`, `Could`,
`could`), blocked by `run_elab validateRewriteAdapters` in
`FormalSystem/Automation/ProofMode/Rewriting.lean` demanding a `Congruence` step per position
label; and a named-label form of `lunfold`/`lfold`, blocked because selecting by label needs
`judgment?`, which lives in the derivation tier. Both are views-tier items, and the views tier is
inside the gate's measured rule set. A third, from `## Where the work sits`: Until and Since
induction generalizing invariance is "proposed and not yet derived" — out of this gate's
fragments, and gate two's.

Two further seeds read off the sources themselves rather than the records.
`FormalSystem/Automation/ProofMode/Close.lean:67` carries the error
`"lclose closes TM goals only; this goal is a TM⁺ derivation, which has no …"`, which is the
TM⁺ propositional closer that `records/proof-mode.md`'s dimension 4 already names as its gap.
It will not bite this gate: `TheoremEntry` is `Formula`-only by type, so every entry in the
85-entry pool is a TM statement and no TM⁺ goal arises — which is itself worth stating in the
gate report, so that a clean run is not read as evidence the TM⁺ gap has closed.
`FormalSystem/Automation/ProofMode/Carrying.lean:102` records that a TM⁺-only carrying row has no
rule to apply in TM, for the same reason and with the same consequence.

**Not incorporated, and recorded as such.** Three delegated sweeps were dispatched over the
registry/pairing mechanics, the per-declaration rule partition, and the diagnostics/baseline
surface. None returned within this dispatch. Every claim, figure and quotation in this report
comes from a file read directly or a probe run directly, listed above; nothing is attributed to
a delegated result. The one piece of their scope that is genuinely unfinished here is the
per-declaration allow-list the description requires the plan to fix: this report establishes the
partition at module granularity, with the mixed modules named, and leaves the per-declaration
enumeration to the plan, where the description places it ("Enumerate the in-scope rules in the
plan, before any script is written").
