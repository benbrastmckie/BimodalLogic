# Implementation Plan: Task #947

- **Task**: 947 - proof_mode_reprove_perpetuity (M3, gate one: first fragment sweep)
- **Status**: [IMPLEMENTING]
- **Effort**: 24 hours
- **Dependencies**: 946 `proof_mode_always_sometimes_scopes` (completed), 955 `proof_mode_close_leaves_with_automation` (completed), 961 `proof_mode_axiom_audit_and_cost_baseline` (completed), 971, 973, 1001 `remeasure_proof_mode_cost_baseline` (completed), M18 library layout and registry (implemented, no record)
- **Research Inputs**: specs/947_proof_mode_reprove_perpetuity/reports/01_proof-mode-adequacy-gate-one.md
- **Artifacts**: plans/01_proof-mode-adequacy-gate-one.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

**Starting commit**: `9c150fa0b5fe4032dc839d4a84313dfe13c3429e` (`9c150fa0b`). Every baseline
figure recorded in this plan was measured at plan time against that commit.

## Overview

Gate one measures whether the derivation proof mode, restricted to the scope chain, the leaf
closer and the views tier, writes shorter scripts than the library's hand proofs. The research
established that the gate cannot measure anything today: the pairing command that must elaborate
each script rejects every leaf-automation script at compile time, the diagnostic emitters key
every reprove'd declaration as `unregistered`, and the cost baseline the report must quote is
stale. This plan therefore opens with four repair phases, not with measurement. It then creates
the `BimodalLib/ProofMode/` tree with a mechanical no-citation check, lands the fixed 19-entry
selection as run-A scripts, lands the run-B variants under the excluded rule set, builds the
one-command sweep, and closes with the report and its GO / RE-PLAN verdict.

The selection and the per-declaration allow-list are fixed **in this file**, before any script is
written, as the description requires. Neither is left to the implementer.

### Research Integration

Six findings from the research report drive the phase order directly:

1. **`reprove` cannot accept a `noncomputable` term.** `BimodalLib/Pairing.lean` calls
   `addAndCompile` on both the script declaration and its `ReproofEntry` row; `lclose` routes
   through `tautologyDerivableFc'`, which is `noncomputable` because the deduction theorem rests
   on `Classical.propDecidable`. 41 of the 85 pool entries are one-tactic `lclose` wins, so a
   selection fixed before this repair would be a selection whose majority cannot be landed. This
   is Phase 2, and the exit criterion is a landed `closed_with_leaf_automation` script.
2. **Every gate record keys as `unregistered`.** `fragmentOf`/`statementIdOf` in
   `BimodalLib/Diagnostics/Emit.lean:241,260` read the `register_theorem` row, which a
   `reprove`-created declaration does not have. Phase 3.
3. **`reprove X as Y := X` compiles clean** — the command enforces the statement's type and
   nothing about the proof's provenance, while the reference proof is unavoidably in scope. A
   `getUsedConstants` check separates the two cases (measured: honest script 7 constants,
   reference absent; citing script 2 constants, reference present). Phase 5.
4. **The length unit must be mechanized and the zero denominator guarded.** `script_length`,
   `hand_proof_length`, `tactic_count` and `distinct_tactics` are all caller-supplied;
   `CompareRecord.lengthRatioWellFormed` exists at `Record.lean:456` with no call site; a `hand`
   reference of length 0 silently emits `length_ratio: null`, indistinguishable from the
   `extracted` case. Phase 3.
5. **The cost baseline is stale and will go stale again** the moment Phase 3 edits
   `BimodalLib/Diagnostics`. Phase 4 re-pins, scheduled after Phase 3 rather than before it.
6. **`lstart` is unusable against a closed registered statement.** On a closed statement with no
   names it emits "'lstart' tactic does nothing" from `linter.unusedTactic`, and CI builds
   `BimodalLib` with `--wfail`. Scripts open with `intro fc φ` and go straight to `lintro`. This
   is recorded as a gate finding, not worked around silently — see Phase 12.

### Prior Plan Reference

No prior plan. `specs/947_proof_mode_reprove_perpetuity/plans/` did not exist before this file.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` was set, so no roadmap
phases are added and `specs/ROADMAP.md` was not consulted. The task's own milestone anchor is M3,
gate one, in `records/proof-mode.md`.

## Premise Re-Validation

The dispatch flagged the description's trigger-class lines. Each was checked against the research
report and against live state at `9c150fa0b`. Results, stated even where they only confirm the
description unchanged:

| Claim in the description | Result at `9c150fa0b` |
|---|---|
| The contributed temporal merge "touched 19 files and 1485 insertions" | **Not reproducible.** The commit is `a7be7db65`; `git show --stat` reports 45 files / 2198 insertions overall, and 26 `FormalSystem/` files / 1713 insertions. No slice reproduces 19/1485. |
| `Temporal.lean +341`, `Discrete.lean +77`, `Modal.lean +55`, `Basic.lean +44`, `Meta.lean +32` | **Exact, all five.** Read directly off `git show --stat a7be7db65`. The commit identification is therefore confirmed; only the aggregate figure fails to reproduce, and it is load-bearing for nothing, because this plan builds the allow-list per declaration rather than from insertion counts. |
| The merge's remaining work landed "in the new Carrying.lean, TemporalBoolean.lean, TemporalZTime.lean and the Theorems/ProofMode/TemporalComposition tree" | **Confirmed** for the three new `Automation/ProofMode/` files (Carrying.lean +91, TemporalBoolean.lean +167, TemporalZTime.lean +94 at `a7be7db65`). The `TemporalComposition` tree no longer exists: it was flattened at `6c1b0fb31`. |
| `Basic.lean` and `Discrete.lean` are current module names | **False, as the research reported.** Both were renamed into family names at `a69c86ab4`. The allow-list below names the family modules. |
| `FormulaViews.lean` "arrived with the logical-rewriting contribution and was extended by the temporal one" | **Confirmed.** `lunfold`/`lfold` first appear at `3c7197f84` (the rewriting contribution); `a7be7db65` adds 8 lines to the same file. |
| The cost baseline must be re-measured before the comparison | **Confirmed, and still red.** `bash scripts/proof-mode-cost-baseline.sh` exits 3 at `9c150fa0b`: pinned `dc5939dfd518c2fa526fe51f241e9cb8f3521e37`, current measured-surface head `c49884d8c1deb9befc0c119bf16e905664ae3dd1`, "Nothing was measured". Identical to the research's measurement at `554c035d4`, so HEAD moving did not change it. |
| The six principles P1–P6 are registered entries | **Confirmed.** All six appear by their own names in `BimodalLib/INDEX.md`'s `ModalTemporalBoolean, Base (29)` table, alongside the other 8 in-scope Perpetuity rows. |
| "Nothing is added under FormalSystem/Examples/" | **Honored.** No phase in this plan writes under `FormalSystem/Examples/`. |
| The research's sibling-concurrency risk on `FormalSystem/Tactic/FormulaViews.lean` | **Closed.** `specs/state.json` shows task 1002 `completed`; the file is no longer held in another task's `file_scope`. No mitigation is carried. |

## The Allow-List, Fixed Per Declaration

The description requires this enumeration in the plan, before any script is written, and warns
that the exclusion is "a per-rule allow-list inside the modules the scope chain itself lives in,
not an import choice". It was derived mechanically: for each `syntax (name := X)` declaration in
`FormalSystem/Automation/ProofMode/` and `FormalSystem/Tactic/`, the introducing commit was read
with `git log --oneline --reverse -S"name := X)" -- FormalSystem/`. The four relevant commits are:

- `8e9af6925` — the original compositional proof mode. **IN**: it is the base the scope chain extends.
- `145e9569f` — task 955, the leaf closer. **IN**: a hard dependency of this gate.
- `2f978cd57` — task 944, `keeping` on the modal scopes. **IN**: scope-chain carrying.
- `44ef23860` — task 946, the always/sometimes tactic surface. **IN**: the scope chain itself, a hard dependency.
- `a7be7db65` — the contributed temporal rules. **OUT** of run A, by the description's ruling.
- `3c7197f84` — the checked-rewriting contribution. **OUT** of run A, except `lunfold`/`lfold`, which the description rules IN as the views tier.

### Run A — in scope; the verdict rests on this run alone

| Tactic | Syntax name | Module | Introduced by | Why in scope |
|---|---|---|---|---|
| `lstart` | `lstart` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core mode entry. **Not exercisable** — see Phase 12. |
| `lintro` | `lintro` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lexact` | `lexact` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lapply` | `lapply` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lsplit` | `lsplit` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lhave` | `lhave` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lcases` | `lcases` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lleft` | `lleft` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lright` | `lright` | `Automation/ProofMode/Boolean.lean` | `8e9af6925` | Core |
| `lclose` | `lclose` | `Automation/ProofMode/Close.lean` | `145e9569f` | The leaf closer (M2), hard dependency |
| `lmodal_intro` | `lmodalIntro` | `Automation/ProofMode/Modal.lean` | `8e9af6925` | Scope opening, core |
| `lmodal_intro … keeping` | `lmodalIntroKeeping` | `Automation/ProofMode/Modal.lean` | `2f978cd57` (task 944) | Scope-chain carrying |
| `lmodal_use` | `lmodalUse` | `Automation/ProofMode/Modal.lean` | `8e9af6925` | Scope elimination, core |
| `lmodal_cases` | `lmodalCases` | `Automation/ProofMode/Modal.lean` | `8e9af6925` | Scope opening, core |
| `ltemporal_intro` | `ltemporalIntro` | `Automation/ProofMode/Modal.lean` | `8e9af6925` | Scope opening, core |
| `ltemporal_intro … keeping` | `ltemporalIntroKeeping` | `Automation/ProofMode/Temporal.lean` | `a7be7db65` | **Disputed — admitted by the decision below** |
| `lsometimes … using` | `lsometimesIntro` | `Automation/ProofMode/Temporal.lean` | `44ef23860` (task 946) | The scope chain itself, hard dependency |
| `lsometimes cases` | `lsometimesCases` | `Automation/ProofMode/Temporal.lean` | `44ef23860` (task 946) | The scope chain itself, hard dependency |
| `lunfold` | `lunfold` | `Tactic/FormulaViews.lean` | `3c7197f84` | The views tier, ruled IN explicitly |
| `lfold` | `lfold` | `Tactic/FormulaViews.lean` | `3c7197f84` | The views tier, ruled IN explicitly |

The carrying table in `Automation/ProofMode/Carrying.lean` is admitted with
`ltemporalIntroKeeping`, on which it is inseparable: it is the rule table that `keeping` consults,
and the research measured the `(□, △)` and `(□, □)` rows as what P1 and P3 actually rest on.

### Run B — excluded from the verdict; measured on a second run of the same selection

| Tactic | Syntax name | Module | Introduced by |
|---|---|---|---|
| `luntil intro` | `luntilIntro` | `Automation/ProofMode/Temporal.lean` | `a7be7db65` |
| `lsince intro` | `lsinceIntro` | `Automation/ProofMode/Temporal.lean` | `a7be7db65` |
| `ltime_reflect` | `ltimeReflect` | `Automation/ProofMode/Temporal.lean` | `a7be7db65` |
| `ltime_reflect using` | `ltimeReflectUsing` | `Automation/ProofMode/Temporal.lean` | `a7be7db65` |
| `ltemporal_cases` | `ltemporalCases` | `Automation/ProofMode/Temporal.lean` | `8e9af6925`, body rewritten at `a7be7db65` |
| `ladvance` | `ladvance` | `Automation/ProofMode/Temporal.lean` | `8e9af6925`, body rewritten at `a7be7db65` |
| `ltemporal_use` | `ltemporalUse` | `Automation/ProofMode/Temporal.lean` | `8e9af6925`, body rewritten at `a7be7db65` |
| `luntil … using` | `luntil` | `Automation/ProofMode/Temporal.lean` | `8e9af6925`, body rewritten at `a7be7db65` |
| `lsince … using` | `lsince` | `Automation/ProofMode/Temporal.lean` | `8e9af6925`, body rewritten at `a7be7db65` |
| the four `lprogress` forms | `lprogress` et al. | `Automation/ProofMode/TemporalBoolean.lean` | file new at `a7be7db65` |
| `luntil`/`lsince expand`/`contract`, `lstep`, `linvariant`, `linduction` | — | `Automation/ProofMode/TemporalZTime.lean` | file new at `a7be7db65` |
| `lrewrite` | `lrewrite` | `Automation/ProofMode/Rewriting.lean` | `3c7197f84` (M17) |
| `lsimp only` | `lsimp` | `Automation/ProofMode/Simplification.lean` | `3c7197f84` (M17) |

The four `8e9af6925`-introduced Temporal.lean entries whose bodies were rewritten at `a7be7db65`
are placed in run B deliberately: their current behaviour is the contributed behaviour, and
admitting a rule on the strength of its introducing commit while measuring its rewritten body
would be the exact leak the description's ruling exists to prevent. None of the 19 selected
entries needs any of them, so the placement costs run A nothing.

`Automation/ProofMode/{Meta,ModalBoolean,RuleRegistry}.lean` expose no user tactic and are
classified in neither run.

### Decision: `ltemporalIntroKeeping` and the carrying table are admitted to run A

**The conflict.** The description requires P1–P6 in the selection and rules the contributed
temporal rules out of the verdict. Those two clauses are jointly unsatisfiable as literally
written: `ltemporal_intro always using [] keeping [hb] as hk` — the form every measured P1–P6
script uses — parses as `ltemporalIntroKeeping` at `Temporal.lean:450`, introduced by
`a7be7db65`. The core `ltemporalIntro` at `Modal.lean:302` has no `keeping` clause at all, so
without the disputed declaration there is no in-scope rule that carries a `□` fact into a `△`
scope, and P1–P6 could only be recorded as `not_closed`.

**The ruling taken, and why.** `ltemporalIntroKeeping` and the carrying table it consults are
admitted to run A as part of the scope chain. The description defines the measured set as "the
rules of the scope chain, the leaf closer and the views tier", and the two tasks it names as the
scope chain — 944 (`keeping` on the modal scopes) and 946 (the always/sometimes surface) — extend
exactly this carrying mechanism; `lmodalIntroKeeping` is already in scope on precisely that
ground, and admitting the modal half of a carrying mechanism while excluding its temporal half
would be an arbitrary cut. The ruling's stated purpose is to keep RE-PLAN reachable, not to make
GO unreachable by withholding the mechanism the mandated entries require.

**What it costs, stated rather than hidden.** This admits one declaration and one rule table from
the excluded merge. It is the narrowest admission that makes the mandated selection measurable:
every other `a7be7db65` declaration stays in run B, and the report must state this admission at
the top alongside the ruling, so a GO is never read as having been earned on an unqualified rule
set. This is carried as a non-blocking `user_decision` on `.return-meta.json`.

## The Selection, Fixed

19 entries. The description requires a stated reason per entry, every rule the scope chain and
the leaf closer provide to be exercised, and no entry that repeats a measurement already taken.

**`Ref` has been resolved and is now the derived figure**, in the schema's own unit of tactic
invocations, measured for all 19 at once by `declTacticCount` over each entry's
fully-qualified registry name. The plan-time figure, non-blank lines, is given beside it. Phase
6's Scope Hypothesis is therefore discharged for the whole selection rather than for the Boolean
fragment alone, and it corrected the table in three ways that matter to the verdict:

1. **The two units rank the entries differently.** The plan-time figures are three to twelve times
   larger, because these hand proofs delegate to term-level combinators: `classicalMerge` is 24
   lines and **one** invocation, `perpetuity2` is 18 lines and **two**. The entry the plan called
   "the largest hand proof in the selection", `perpetuity6` at 86 lines, derives to **7**; the
   largest is `diamond4` at **16**.
2. **There are three zero-denominator rows, not four.** B2, M1 and P5 confirm at 0. **B4
   `casesRule` does not**: it derives to 1, so it is an ordinary row.
3. **The aggregate bar is 82 invocations across 19 entries, a mean of 4.3**, three of them
   against a denominator of zero and so losses whatever the script does. That is the bar a GO has
   to clear, and it is a much harder bar than the line-count figures suggested.

### Boolean fragment (6)

| # | Registered entry | Statement | Ref | Reason |
|---|---|---|---|---|
| B1 | `FormalSystem.Theorems.Combinators.identity` | `A.imp A` | **5** (plan-time: tactic, 9 lines) | The minimal `lintro`/`lexact` pair; the floor against which every longer script is read |
| B2 | `FormalSystem.Theorems.ConnectDerived.lceImpThm` | `(A.and B).imp A` | **0** — zero denominator, confirmed (plan-time: term, 5 lines) | `lcases` on a conjunction; also a zero-denominator row |
| B3 | `FormalSystem.Theorems.Combinators.pairing` | `A.imp (B.imp (A.and B))` | **2** (plan-time: tactic, 13 lines) | `lsplit` — conjunction introduction, the only entry that exercises it |
| B4 | `FormalSystem.Theorems.Propositional.casesRule` | `(φ₁.imp χ).imp ((φ₂.imp χ).imp ((φ₁.or φ₂).imp χ))` | **1** — NOT a zero denominator (plan-time: term, 7 lines) | `lcases` on a disjunction plus `lapply`; disjunction elimination is a result people need to write |
| B5 | `FormalSystem.Theorems.ModalS5.classicalMerge` | `(P.imp Q).imp (((P.imp Formula.bot).imp Q).imp Q)` | **1** (plan-time: tactic, 24 lines) | `lhave` — the only entry that exercises it — plus `lleft`/`lright` on the excluded-middle split |
| B6 | `FormalSystem.Theorems.Propositional.em` | `A.or A.neg` | **2** (plan-time: tactic, 10 lines) | `lclose` alone, one invocation: the leaf closer's own row, and the one entry whose reason *is* the closer |

Exactly one pure-`lclose` row is taken. The research measured five representative Boolean
statements all closing by `lclose` in one tactic; a second such row would repeat B6's
measurement, which the description forbids.

### ModalBoolean fragment (5)

| # | Registered entry | Statement | Ref | Reason |
|---|---|---|---|---|
| M1 | `FormalSystem.Theorems.Perpetuity.boxToPresent` | `φ.box.imp φ` | **0** — zero denominator, confirmed (plan-time: term, 11 lines) | `lmodal_use` alone — modal T, the minimal modal row; also a zero-denominator row |
| M2 | `FormalSystem.Theorems.Perpetuity.diamond4` | `φ.diamond.diamond.imp φ.diamond` | **16** — the largest in the selection (plan-time: tactic, 68 lines) | `lmodal_cases` — opening a possible alternative — against the largest modal hand proof in the fragment |
| M3 | `FormalSystem.Theorems.Perpetuity.modal5` | `φ.diamond.imp φ.diamond.box` | **6** (plan-time: tactic, 18 lines) | `lmodal_intro … keeping` (`lmodalIntroKeeping`, task 944): carrying a `◇` fact through 5 into a `□` body |
| M4 | `FormalSystem.Theorems.ModalS5.tBoxToDiamond` | `A.box.imp A.diamond` | **12** (plan-time: tactic, 55 lines) | `lmodal_intro possibility` — the plain `lmodalIntro` path, which takes no scoped list and is therefore not exercised by M3 |
| M5 | `FormalSystem.Theorems.Perpetuity.modalDualityNeg` | `φ.neg.diamond.imp φ.box.neg` | **5** (plan-time: tactic, 17 lines) | `lunfold`/`lfold` on `◇` as `¬□¬`: the views tier in a purely modal setting |

### ModalTemporalBoolean, Perpetuity section (8)

| # | Registered entry | Statement | Ref | Reason |
|---|---|---|---|---|
| P1 | `FormalSystem.Theorems.Perpetuity.perpetuity1` | `φ.box.imp (△φ)` | **4** (plan-time: tactic, 11 lines) | Required. `ltemporal_intro always … keeping` over the `(□, △)` carrying row |
| P2 | `FormalSystem.Theorems.Perpetuity.perpetuity2` | `(▽φ).imp φ.diamond` | **2** (plan-time: tactic, 18 lines) | Required. `lsometimes cases` (`lsometimesCases`, task 946): the three-way `▽` elimination |
| P3 | `FormalSystem.Theorems.Perpetuity.perpetuity3` | `φ.box.imp (△φ).box` | **4** (plan-time: tactic, 15 lines) | Required. The scope chain composing: `lmodal_intro … keeping` then `ltemporal_intro … keeping` |
| P4 | `FormalSystem.Theorems.Perpetuity.perpetuity4` | `(▽φ).diamond.imp φ.diamond` | **8** (plan-time: tactic, 44 lines) | Required. `lsometimes cases` nested inside a modal scope — measured at 8 invocations, `term_size` 1087 |
| P5 | `FormalSystem.Theorems.Perpetuity.perpetuity5` | `(▽φ).diamond.imp (△φ.diamond)` | **0** — zero denominator, confirmed (plan-time: term, 3 lines) | Required. The decisive zero-denominator row: 13 script invocations against a hand body of 0 in the schema's unit, and a closure of 176 lines |
| P6 | `FormalSystem.Theorems.Perpetuity.perpetuity6` | `(▽φ.box).imp (△φ).box` | **7** — not the largest (plan-time: tactic, 86 lines) | Required. The longest script measured (43 lines, 29 tactic) against the largest hand proof in the selection |
| P7 | `FormalSystem.Theorems.Perpetuity.boxToFuture` | `φ.box.imp φ.allFuture` | **3** (hypothesis resolved) | Plain `ltemporal_intro future` — the core `ltemporalIntro` with no `keeping`, not exercised by P1/P3 |
| P8 | `FormalSystem.Theorems.Perpetuity.bridge1` | `(△φ).box.neg.imp (▽φ.neg).diamond` | **4** (plan-time: tactic, 9 lines) | `lsometimes … using` (`lsometimesIntro`, task 946) — the only `▽` *introduction* in the selection — plus `lunfold`/`lfold` in a temporal setting |

### Rule coverage check

Every run-A rule has a named home: `lintro`/`lexact` B1; `lcases` B2 and B4; `lsplit` B3;
`lapply` B4; `lhave`/`lleft`/`lright` B5; `lclose` B6 pure and as the leaf of most others;
`lmodalUse` M1; `lmodalCases` M2; `lmodalIntroKeeping` M3; `lmodalIntro` M4;
`lunfold`/`lfold` M5 and P8; `ltemporalIntroKeeping` P1 and P3; `lsometimesCases` P2 and P4;
`ltemporalIntro` P7; `lsometimesIntro` P8. `lstart` has no home and cannot have one — Phase 12
records it as a finding.

**Two of these assignments are already falsified by measurement, each in the phase that reached
it, so Phase 12 reports the corrected list rather than this one.** `lleft`/`lright` are assigned
to B5, which cannot exercise them (Phase 6: they introduce a disjunction *goal*, and the only
selected entry with one is B6 `em`, unprovable by choosing a side). `lmodalCases` is assigned to
M2, which cannot exercise it (Phase 7: it strips the goal's own `◇`, leaving `[◇φ] ⊢ φ` on a `◇`
collapse). A third is narrowed rather than falsified: `lfold` is assigned jointly with `lunfold`
to M5 and P8, and M5 needed `lunfold` alone, so `lfold`'s whole coverage now rests on P8.

The pattern behind all three is one thing, and it is itself a gate-one finding: every home here
was assigned from the *shape of a rule's name against the shape of an entry*, never from an
attempted script. A coverage survey done that way cannot distinguish a rule the selection
exercises from one it merely sounds applicable to, and two of its guesses were wrong in the
fragments measured so far.

## Goals & Non-Goals

**Goals**: none.

This plan has no theorem deliverable. Its Lean deliverables are an elaborator repair to a
command, an emitter repair to two diagnostic functions, and 19 (plus run-B) script declarations
created by `reprove`, whose signatures are fixed mechanically by the registry rather than by this
plan. See `## Lean Challenge Statements` and `## Decisions`.

**Non-Goals**:
- Adding any new proof-mode rule or tactic. The description permits the missing-rule list to be
  "added or named with a proposed description"; this plan names, and adds nothing, which keeps
  `FormalSystem/` entirely untouched. See `## Reasoned Exclusions`.
- Re-proving the rule-shaped half of `FormalSystem/Theorems/Perpetuity/`. The registry's row type
  cannot hold a declaration that takes a derivation among its premises; 61 rules and 85
  context-form derivations under `FormalSystem/Theorems/` are unregistrable by construction.
- Anything under `FormalSystem/Examples/`, which the revised description excludes explicitly.
- The ten Perpetuity supporting lemmas filed at `TemporalBoolean` — see `## Reasoned Exclusions`.
- Deciding adoption. A GO opens `theorem_library_stability_entries` and five further records;
  this task computes the verdict and writes it down, and opens nothing itself.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan commits to no theorem statement of its own. Rationale is recorded under `## Decisions`.

## Decisions

- **Zero Lean goals, declared deliberately.** A `reprove`-created declaration's signature is
  `(← getConstInfo X).type` — the registered statement's own type, binders and all — so pinning
  it in a Challenge module would restate a signature the registry already fixes, and would drift
  the moment the registry row changed. A Challenge module also cannot host a `reprove` command: it
  is assembled standalone with `sorry` bodies, while `reprove` requires the registry row and the
  `BimodalLib` import closure. The remaining Lean edits (Phases 2–3) change a command elaborator
  and two emitter functions, neither of which is a theorem. The marker is therefore the honest
  declaration, not an evasion.
- **One re-pin of the cost baseline, after Phase 3, not two.** *(Falsified in execution, and
  recorded here rather than left as a stale green: the premise below — that Phase 3 is the only
  phase touching the measured surface — did not hold. Phase 6 had to extend the length unit's own
  source search path in `BimodalLib/Diagnostics/Emit.lean`, which is inside the surface, so the
  baseline went stale at exit 3 the moment Phase 6 committed and was re-pinned again at
  `ae5f0158a`. The recurring obligation is therefore: **re-pin after any phase that touches
  `BimodalLib/Diagnostics`, `FormalSystem/Automation/ProofMode`,
  `FormalSystem/Theorems/ProofMode` or the cost probe**, and check the baseline's exit status at
  the end of every such phase rather than scheduling the re-pin once.)* The research recommended
  a re-pin before the quote and a second after the last surface-touching phase. `scripts/proof-mode-cost-baseline.sh`'s
  `SURFACE` array is `FormalSystem/Automation/ProofMode`, `FormalSystem/Theorems/ProofMode`,
  `BimodalLib/Diagnostics` and the cost probe — read directly at `9c150fa0b`. Phase 3 is the only
  phase in this plan that touches any of them: `BimodalLib/Pairing.lean`, `BimodalLib/ProofMode/`,
  `scripts/` and the new sweep probe are all outside the array. A single re-pin scheduled after
  Phase 3 is therefore strictly better than two, and a pre-Phase-3 re-pin would be measured
  against code Phase 3 then changes.
- **The length unit is tactic invocations, and a term-mode hand reference measures 0.** The
  original description asked for "non-blank proof lines *and* tactic/term-step count"; the
  revision defers to the implemented schema, which carries one `script_length`/`hand_proof_length`
  pair. Non-blank lines is not well-defined without a pinned attribution rule — the research's two
  passes over the Perpetuity directory differed by up to 3× per declaration. A term-mode reference
  genuinely has zero tactic invocations, so a script of length ≥ 1 against it is a measured
  **loss**, not an unmeasured null. Phase 3 therefore changes the documented null rule to
  "`extracted` **or** a zero denominator" and makes the majority count read `script_length`
  against `hand_proof_length` directly rather than through the ratio, so a null can never read as
  "unmeasured" for a hand reference. Four of the 19 selected entries (B2, B4, M1, P5) are
  zero-denominator rows, and P5 is the one the verdict is most sensitive to.
- **Hand-proof length is the declaration's own body, with the closure reported beside it as a
  separately labelled second figure.** Counting a reference's closure while not counting the
  mode's own rule closure on the script side is incoherent, so body-only is the symmetric choice.
  The verdict is sensitive to it — on body-only P5 is a loss; on closure-inclusive it is a large
  win — so the report carries both, as task 946's own table did, and says which the verdict uses.
- **`BimodalLib/INDEX.md` is regenerated once, in Phase 12.** Every `reprove` row moves it:
  `BimodalLib/Index.lean:297` generates a `## Second proofs` section, which reads "0 second proofs"
  at `9c150fa0b`. The declaration of that path is owed in every script-adding phase regardless,
  and is made. The regeneration itself is deferred because the detecting check
  (`scripts/library-index.sh --check`) is a `verify-all`/CI check and is **not** in
  `.githooks/pre-commit` — verified by reading the hook, whose only check is
  `typst-sync-check.sh --counts-only`. Regenerating per phase would take the shared `.lake` lock
  five extra times for a surface nothing blocks on.
- **No in-scope rule addition, so `FormalSystem/` is untouched.** This keeps the gate honest in a
  second way beyond scope discipline: a rule added during the sweep would be a rule the sweep then
  measured, which is the same circularity the description's own ruling guards against.

## Reasoned Exclusions

- **`FormalSystem.Theorems.Perpetuity.boxToPast`** (`φ.box.imp φ.allPast`). Excluded: it would
  repeat P7's measurement with the temporal direction mirrored, and the description forbids an
  entry that repeats a measurement already taken. Recorded in the report as covered-by-symmetry.
- **`FormalSystem.Theorems.Perpetuity.bridge2`**, `boxToBoxPast`,
  `boxDiamondToFutureBoxDiamond`, `boxDiamondToPastBoxDiamond`, `persistence`. The five remaining
  in-scope Perpetuity rows. Each exercises a rule already covered by a selected entry;
  `persistence` is the composition of M3 and P1 and would repeat both. The description says the
  selection "is meant to be small enough to finish and is enlarged later only where a sweep shows
  something unexercised" — these five are the first candidates for that enlargement, and the
  report names them as such.
- **The ten Perpetuity supporting lemmas filed at `TemporalBoolean`**: `alwaysDne`, `alwaysDni`,
  `alwaysToFuture`, `alwaysToPast`, `alwaysToPresent`, `futureKDist`, `pastKDistFromFuture`,
  `pastPresentFutureToAlways`, `temporalDualityNeg`, `temporalDualityNegRev`. Their statements name
  no modal operator, so `profileF` files them at `TemporalBoolean`, outside this gate's three
  declared fragments. They are gate two's inheritance (M5, `proof_mode_reprove_temporal_slice`),
  and the report must name all ten in its own words and route them there.
- **The 41 `TemporalBoolean` entries and the 15 non-Perpetuity `ModalTemporalBoolean` rows.**
  Outside the declared fragments, or outside the Perpetuity section of `ModalTemporalBoolean`.
- **The gate-collision condition the research recommended recording in
  `context/project/lean4/patterns/plan-authoring-gate-collisions.md`** — that a task adding
  `register_theorem` or `reprove` rows owes a `scripts/library-index.sh` run in the same phase.
  Excluded from this task's edits on two independent grounds. First, `.claude/**` in this tree is
  a gitignored deploy artifact regenerated from a source store, so a hand-authored edit there
  would be silently wiped. Second, that source store resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/lean`, which is a **different
  repository** — and the task-siting rule places a task whose edit target is a source-store path
  in the repository whose filesystem holds it, not here. Phase 12's implementer records it as a
  follow-up for that repository instead of editing across the boundary. The condition itself is
  already honored inside this plan: every `reprove`-adding phase declares `BimodalLib/INDEX.md`,
  and Phase 12 regenerates it.
- **Adding `lstart` coverage by weakening the lint.** `lstart` cannot appear in a gate script: on
  a closed registered statement it emits `linter.unusedTactic`, and CI builds `BimodalLib` with
  `--wfail`. Suppressing the linter to get coverage would manufacture the measurement the gate
  exists to take. It is recorded as a `script_too_awkward` finding instead.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 2's repair does not generalize: `lclose` lands but some other in-scope tactic is also `noncomputable` by a different route | H | M | Phase 2's exit criterion is a landed `closed_with_leaf_automation` script (B6), and Phase 6's is all six Boolean scripts landing. A second `noncomputable` route surfaces in Phase 6 at the latest, before the modal and temporal fragments are attempted. |
| The declared `file_scope` undercounts badly, and `git-commit-scoped.sh`'s containment guard silently drops real paths | H | **H** | The task's `file_scope` at `9c150fa0b` is five entries; this plan touches roughly eighteen. `scripts/plan-file-scope-harvest.sh` harvests each phase's `Files to modify` block, so every path is declared per phase below. Phase 1 additionally widens the task's own scope via `update-task-status.sh --file-scope-add` before any commit. The guard exposes no `--allow-out-of-scope` flag, so a missed path surfaces as a staging failure, not a warning. |
| The verdict turns on a figure the schema records as caller-supplied | H | M | Phase 3 mechanizes both lengths: the script side counted inside `#reprove_record` from the wrapped command's own `Syntax`, the hand side by re-parsing the reference's declaration range with `Lean.Parser.runParserCategory`. A prototype textual counter returned 4, 2, 5, 15, 1 and 8 for P1–P6 — `perpetuity2` scoring 2 over a 14-line body — so a textual counter is not an acceptable fallback. |
| A short-name collision mis-measures a reference proof | M | M | `boxToFuture` resolves under two namespaces: `Theorems.Perpetuity.boxToFuture` (the registry row) and `Theorems.ProofMode.ModalTemporalBoolean.boxToFuture`. Every measurement resolves by fully-qualified name through `getConstInfo`, never by short name or grep. Phase 6 carries this as its Scope Hypothesis. |
| `scripts/library-index.sh --check` is red before this task starts and the task is blamed | M | H | Measured red at `9c150fa0b` (exit 1). Phase 1 regenerates it, which makes the criterion absolute from Phase 1 onward rather than baseline-relative. The 11 missing rows are at `TemporalBoolean`, so the selection pool is unaffected in content. |
| A new directory trips the twelve-check gate in unbudgeted ways | M | M | Enumerated per phase below from the `BimodalLib/Countermodels/<Fragment>/` precedent, read at plan time: one directory per fragment each with its own `README.md` carrying a `Last verified:` date; a `Complete.lean` in the parent importing every entry module; an explicit import line per module in the hand-maintained `BimodalLib.lean` (`mk_all --check` covers `FormalSystem` only); `check-copyright-headers.sh` and `check-header-attribution.sh` both name `BimodalLib` among their roots; `lint-style`'s long-file ceiling is 1500 lines. |
| The sweep's probe is exercised by nothing | M | M | `scripts/check-evidence-probes.sh`'s `WIRED` array does not hold the cost baseline's own probe, and that script is not one of `verify-all.sh`'s checks — so the precedent's probe is exercised by nothing automatic. Phase 11 adds the new probe to `WIRED` in the same phase that creates it. |
| A `verify-all` red from a concurrent sibling is misread as this task's regression | L | M | A recorded hazard in this repository: the aggregate exit status of `check-module-invariants.sh --no-build` can flip from a sibling's in-flight edits to a file this task never touched. Every criterion below names its sub-check and is read per-check, never by an aggregate exit code alone. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 5 | 2 |
| 3 | 4, 6, 7, 8 | 3, 5 |
| 4 | 9 | 8 |
| 5 | 10, 11 | 6, 7, 9 |
| 6 | 12 | 1, 4, 10, 11 |

Phases within the same wave can execute in parallel. Phases 6, 7 and 8 write into three disjoint
fragment directories; Phase 9 is serialized after Phase 8 because both write
`BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`.

### Phase 1: Regenerate the registry index and widen the task's file scope [COMPLETED]

**Goal**: clear the pre-existing `library-index.sh` red so that every later phase's index
criterion can be absolute, and widen the task's declared `file_scope` so the containment guard
does not drop this plan's real paths.

**Tasks**:
- [x] Run `bash scripts/library-index.sh` to regenerate `BimodalLib/INDEX.md`, then
      `bash scripts/library-index.sh --check` to confirm it is green. *(completed: generator exit 0,
      `--check` exit 0; measured red at exit 1 immediately before)*
- [x] Confirm the regenerated header reads 227 registered theorems, not 216, and that the eleven
      added rows are at `TemporalBoolean` — i.e. that the gate's selection pool is unchanged in
      content. *(completed: header reads 227; `TemporalBoolean` 116 -> 127 is the whole +11, while
      `Boolean` 41, `ModalBoolean` 30 and `ModalTemporalBoolean` 29 are unchanged. All 19 selected
      entries re-confirmed present by fully-qualified name in the regenerated index.)*
- [x] Widen the task's declared scope with a single
      `bash .claude/scripts/update-task-status.sh preflight 947 plan <session_id> --file-scope-add='[...]'`
      call naming every path this plan's phases declare below. *(deviation: altered — already
      landed before this dispatch. `specs/state.json` carried 32 `file_scope` entries at dispatch
      start, against the phase's own `>= 18` criterion, so no `--file-scope-add` call was made.)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the only edit is one generated file, and `bash scripts/library-index.sh --check`
is the single check that reads it.

**Files to modify**:
- `BimodalLib/INDEX.md` - regenerated from the kernel-checked registry rows
- `specs/state.json` - `file_scope` widened via `update-task-status.sh`

**Verification**:
- `bash scripts/library-index.sh --check` exits 0. This criterion is **absolute**, not
  baseline-relative, precisely because this phase is the deliberate in-scope cleanup that makes it
  true: measured at `9c150fa0b` it exits **1** with "BimodalLib/INDEX.md is stale" (227
  `register_theorem` lines against the committed index's stated 216).
- `jq '.active_projects[] | select(.project_number==947) | .file_scope | length' specs/state.json`
  returns at least 18.

---

### Phase 2: Admit a noncomputable term through the pairing command [COMPLETED]

**Goal**: make `reprove` accept a script whose term is `noncomputable`, at both of its
declaration sites, so that a leaf-automation script can be landed at all.

**Tasks**:
- [x] Reproduce the blocker first, so the repair is measured against a known red:
      `reprove FormalSystem.Theorems.Propositional.em as pmEm := by intro fc A; lclose` must fail
      with "failed to compile definition, consider marking it as 'noncomputable' because it
      depends on 'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc''".
      *(completed: reproduced verbatim, and the second cascade error with it — two errors, the
      second naming the script constant.)*
- [x] In `BimodalLib/Pairing.lean`, replace the `addAndCompile` call for the script constant with
      a route that does not compile when the term is noncomputable — either an explicit
      `noncomputable` modifier on the `reprove` syntax, or detection of the condition followed by
      `addDecl`. *(completed: the first route. `noncomputable reprove X as Y := t` routes both
      declarations through a private `addDefn`, which calls `addDecl` and `addNoncomputable`
      instead of `addAndCompile`. `noncomputable` works as a leading token of a custom command
      despite also leading Lean's own `declaration` parser — verified in isolation before the
      edit, after a stale-`.olean` probe wrongly suggested otherwise.)*
- [x] Apply the same change to the second declaration site, the `BimodalLib.Reproofs.Y`
      `ReproofEntry` row, which the research measured as a second cascade error rather than a
      consequence of the first. *(completed: both sites call `addDefn` with the same flag — a row
      whose `proof` field is noncomputable is itself noncomputable, so they never diverge.)*
- [x] Confirm the separate-helper workaround is no longer needed and the direct form works:
      `reprove … as pmEm := by intro fc A; lclose` elaborates and compiles. *(completed: the
      direct form lands both constants, each tagged `noncomputable`, asserted by `run_cmd` in the
      acceptance test rather than read off a probe.)*
- [x] Add an acceptance test for the noncomputable route and a `#guard_msgs` negative test for any
      new `throwError` path this repair introduces. *(deviation: altered — the repair introduces
      no new `throwError` path, so the owed `#guard_msgs` test is pinned on the stronger thing
      instead: the two-error `dependsOnNoncomputable` message the command emits when the modifier
      is omitted. The test module is `Tests/BimodalLibTest/PairingNoncomputableTest.lean`, not
      the plan's declared `Tests/BimodalTest/Automation/ProofMode/PairingNoncomputableTest.lean`:
      `BimodalTest` imports no `BimodalLib` module anywhere, and the lakefile's header enumerates
      the sanctioned inter-library edges, so the declared path would have added an unenumerated
      `BimodalTest -> BimodalLib` edge. `Tests/BimodalLibTest.lean` carries the import instead of
      `Tests/BimodalTest.lean`. Both statements are registered locally in the new module, as
      `ProofFragmentTest.lean` already does for `identity`, because importing
      `BimodalLib.Theorems.Boolean.Base` into this test library makes two of its modules declare
      the same registry constants — measured as a hard import clash on `identity`.)*
- [x] Add the paragraph `docs/reference/bimodal-lib.md`'s pairing section is missing: the
      `noncomputable` route, and which proof-mode tactics need it. *(completed as a
      `### A noncomputable second proof` subsection, naming `lclose` as the one tactic that
      needs it and listing the structural and scope rules that do not.)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: the change is to one command's elaborator whose call sites are the
`BimodalLib` modules that invoke `reprove`, so
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` plus the
`BimodalTest` module holding the new acceptance test covers the enumerated one-hop dependent set.

**Files to modify**:
- `BimodalLib/Pairing.lean` - both declaration sites routed so a noncomputable term is admitted
- `Tests/BimodalLibTest/PairingNoncomputableTest.lean` - acceptance test plus the `#guard_msgs` negative test *(relocated from `Tests/BimodalTest/Automation/ProofMode/`; see the task annotation above)*
- `Tests/BimodalLibTest.lean` - import line for the new test module *(relocated from `Tests/BimodalTest.lean`)*
- `Tests/BimodalLibTest/PairingTest.lean` - a pointer to the new module, recording why the two sets of imports cannot share one
- `docs/reference/bimodal-lib.md` - the pairing section's noncomputable paragraph
- `typst/generated/status.typ` - regenerated: the new test module moves the tracked test file and line counts, and `typst-sync-check.sh --counts-only` is the blocking pre-commit gate

**Verification**:
- A `reprove` of `FormalSystem.Theorems.Propositional.em` whose script is `intro fc A; lclose`
  elaborates and compiles, and its `BimodalLib.Reproofs.*` row is present in the environment.
  This is the phase's exit criterion, and it is the thing the research measured as impossible.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` succeeds
  with no warning, under the `--wfail` posture CI uses.
- The new negative test's `#guard_msgs` block matches.

---

### Phase 3: Teach the emitters the reprove row and mechanize both lengths [COMPLETED]

**Goal**: make a diagnostic record over a `reprove`-created declaration key to its paired
registry row, and make both length figures derived rather than asserted, with the
zero-denominator case refused rather than silently nulled.

**Tasks**:
- [x] In `BimodalLib/Diagnostics/Emit.lean`, give `fragmentOf` (line 241) and `statementIdOf`
      (line 260) a fallback: when `BimodalLib.rowName declName` is absent but
      `reproofPrefix ++ declName` exists, resolve the paired `TheoremEntry`'s fragment and
      registry key from it. *(completed as `pairedStatementOf?` plus `governingRowName?`. The
      pairing is recoverable without reducing or evaluating anything: the `ReproofEntry.mk`
      application's first argument is literally the constant `BimodalLib.Registry.X`, so the
      statement name is that head constant with the registry prefix stripped.)*
- [x] Confirm the measured symptom is gone: a `#reprove_record` over a `reprove`-created `pmP1`
      must no longer emit `"statement":"unregistered:…"`, `"fragment":"unregistered"`, and the
      matching `#compare_record` must no longer emit `"statement_fragment":"unregistered"`.
      *(completed: both records key to `FormalSystem.Theorems.Perpetuity.perpetuity1` with
      `fragment` and `statement_fragment` both `ModalTemporalBoolean`. No `unregistered` value
      in any of the three fields.)*
- [x] Count the script side inside `#reprove_record`, from the wrapped command's own `Syntax`, by
      traversing its tactic-category nodes — replacing the caller-supplied `tactic_count` and
      `distinct_tactics` with derived values, preserving the measured semantics
      (`tactic_count` is the list length, `distinct_tactics` is that list deduplicated in
      first-use order). *(completed as `tacticInvocations`. An invocation is a `tactic`-category
      node whose OWN leading token is a word; both qualifications are load-bearing and are
      recorded in the module. The `tactics` argument is removed from the syntax rather than
      cross-checked, so the figure cannot be asserted at all.)*
- [x] Count the hand side by re-parsing the reference's declaration range with
      `Lean.Parser.runParserCategory`, in the same unit. *(completed as `declTacticCount`, used
      for BOTH sides of a comparison, so the two are one traversal of one category. The source
      comes from the declaring module via `getSrcSearchPath` when the declaration is imported,
      and from `(← read).fileMap.source` when it is local to the file being elaborated — the
      gate's own case, since a script and its `#compare_record` share a module.)*
- [x] Give `CompareRecord.lengthRatioWellFormed` (`Record.lean:456`) a call site at the emitter,
      and change the invariant it asserts to: `length_ratio` is null exactly when
      `reference_kind` is `extracted` **or** `hand_proof_length` is 0. *(completed; the call site
      throws on violation. **Plan inconsistency resolved here, not silently**: this phase's own
      verification bullet asks instead that a `kind "hand"` record with a zero
      `hand_proof_length` be REFUSED, which would make this bullet's second disjunct
      unreachable, and which Phase 9 contradicts by requiring P5 to emit exactly such a record.
      Resolved in favour of this bullet and the plan's `## Decisions` section, which calls only
      for the amended rule plus a direct two-length majority count and never for a refusal. The
      zero-denominator record is pinned by the new `termOnlyRef` fixture: `hand_proof_length` 0,
      `length_ratio` null, `reference_kind` `hand` — distinguishable from the `extracted` null
      by the two fields every record carries.)*
- [x] Update `docs/reference/diagnostics.md` to state the amended null rule and to add the
      subsection the research recommends: that a verdict resting on a supplied figure rests on an
      assertion, and that these figures are now derived. *(completed as
      `### The length unit is derived, not supplied`, which carries the measurement below rather
      than the argument alone, and the error table grew from 8 rows to 12.)*
- [x] Keep the collector's two-way key assertion satisfiable: the reference page's `fields` array
      and the emitted key set must still agree in both directions. *(completed:
      `bash scripts/proof-mode-cost-baseline.sh --check-fields` exits 0, "field tables parse
      cleanly (25 fields)". No emitted key changed — only how four of them are computed.)*

**Measured on landing, and load-bearing for the verdict**: of the 57 caller-declared tactic lists
in `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, **31 disagree with the derived
count**. All fifteen rows of the `lintro`/`lexact` ladder (`i02`–`i16`) declared a count of 2
while the derived counts run 3, 4, 5, …, 17 — a constant where the rows exist to exhibit growth.
Several scripts omit tactics their author wrote (`m01` declared 3, derived 7). The single
script-against-hand-proof `#compare_record` the probe carried was declared `lengths 3 3`, parity,
and derives to script 3 against hand 2, a 1.5× **loss**. The plan's risk entry "the verdict turns
on a figure the schema records as caller-supplied" was not hypothetical.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: the change is to two emitter functions and one record invariant whose
call sites are the diagnostics emitters and the probe modules that invoke them, so
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` plus a
`#reprove_record`/`#compare_record` pair run over a reprove'd declaration covers them.

**Files to modify**:
- `BimodalLib/Diagnostics/Emit.lean` - `fragmentOf`/`statementIdOf` reprove-row fallback; derived tactic and length counts
- `BimodalLib/Diagnostics/Record.lean` - `lengthRatioWellFormed` call site and the amended null rule
- `docs/reference/diagnostics.md` - amended null rule, plus the derived-versus-supplied subsection
- `Tests/BimodalLibTest/DiagnosticsTest.lean` - the removed arguments, the re-derived expectations, the zero-denominator fixture, and the ninth pinned error path *(undeclared at plan time: the plan did not anticipate that removing the arguments changes this file's call sites and three of its pinned records)*
- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` - the removed arguments at its 76 `#reprove_record` and 1 `#compare_record` call sites *(undeclared at plan time, and the file whose 31 wrong figures the change surfaced)*
- `typst/generated/status.typ` - regenerated: `DiagnosticsTest.lean` grew, which moves the tracked test line count behind the blocking pre-commit gate

**Verification**:
- A `#reprove_record` over a `reprove`-created declaration emits the paired registry key and the
  paired fragment, with no `unregistered` value in `statement`, `fragment` or
  `statement_fragment`.
- A `#compare_record` with `kind "hand"` and a zero `hand_proof_length` is **refused** with the
  emitter's own error, rather than emitting `"length_ratio":null`. The research measured the
  unfixed emitter accepting exactly this and emitting a silent null.
- `bash scripts/proof-mode-cost-baseline.sh --check-fields` (the fields-only mode) still agrees
  with `docs/reference/diagnostics.md` in both directions.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` succeeds
  with no warning.

---

### Phase 4: Re-pin the cost baseline [COMPLETED]

**Goal**: make the figures the report quotes figures somebody measured, against the surface as it
stands after Phase 3.

**Tasks**:
- [x] Read the new measured-surface head with the script's own `SURFACE` paths
      (`FormalSystem/Automation/ProofMode`, `FormalSystem/Theorems/ProofMode`,
      `BimodalLib/Diagnostics`, and the cost probe) rather than repository HEAD. *(completed:
      `6b0179129`, read with the document's own step-1 `git log -1` over exactly those four
      paths.)*
- [x] Run `bash scripts/proof-mode-cost-baseline.sh --pin <surface head> --stamp-commit <same sha>
      --stamp-date <YYYY-MM-DD>` and update the document's provenance block, following that
      document's own three-step procedure. *(completed, and the procedure's step-1 warning earned
      its place: the first re-pin at `ff5e80358` was invalidated by this phase's own correction to
      the probe's unit comment, which is inside the measured surface. That correction was
      committed on its own as `6b0179129` and the measurement retaken against it, so the stamped
      commit is the commit whose code was measured. `--pin`-free reproduction then exits 0, and
      two `--json` runs are byte-identical.)*
- [x] Record, in the document, which of the gate's clauses its dataset still cannot answer: it
      carries one script-against-hand-proof comparison, three term-mode escapes with no hand-proof
      length for any of them, and 48 of 109 positive acceptance scripts. The gate's own
      length-comparison dataset is produced by this task and inherits nothing. *(completed: the
      three gaps were already named on the page; this phase added the fourth statement the plan
      asks for — that the sweep's own dataset inherits none of it — so a green figure there
      cannot be read as a green gate.)*

**Two figure corrections this re-pin forced, recorded rather than quietly absorbed.** First, the
page's one script-against-hand-proof row read **3 against 3, ratio 1.0, parity**, and was a
**unit** error rather than a measurement error: it counted tactic invocations on the script side
and *constructor applications* on the hand side, as its own row label said. Derived in one unit it
is 3 against 2, ratio **1.5 — a loss**. Second, the heartbeat column of the headline ladder moved
by one or two counts per row (21 to 185 across depths 1 to 16, against 20 to 183), which is the
re-measurement and not a regression; the term-size column reproduced **exactly**, all sixteen
rows, so the `5n² + 17n + 41` fit and the quadratic-versus-linear finding are untouched. The
derived `tactic_count` for the ladder is `n + 1` at every depth, which is the figure the fifteen
constant 2s were standing in for.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: the edit is confined to one document and its dataset sidecar, and
`bash scripts/proof-mode-cost-baseline.sh` is the single check that reads both.

**Files to modify**:
- `docs/development/proof-mode-cost-baseline.md` - provenance block re-pinned; the cannot-answer paragraph; the corrected comparison row and heartbeat column
- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` - the corrected unit claim on the one comparison *(undeclared at plan time; inside the measured surface, so committed separately before the measurement)*
- `data/proof-mode-diagnostics.jsonl` - re-measured records *(untracked: this repository ignores `/data` outright)*
- `data/proof-mode-diagnostics_metadata.json` - re-measured sidecar *(untracked, as above)*

**Verification**:
- `bash scripts/proof-mode-cost-baseline.sh` exits **0**, not 3. Absolute, because this phase is
  the deliberate in-scope cleanup that makes it true: measured at `9c150fa0b` it exits **3**,
  "STALE BASELINE", pinned `dc5939dfd518c2fa526fe51f241e9cb8f3521e37` against surface head
  `c49884d8c1deb9befc0c119bf16e905664ae3dd1`, "Nothing was measured".
- The document's recorded pin equals the surface head computed from the script's own `SURFACE`
  paths, in both commit positions.

---

### Phase 5: Create the ProofMode tree and the mechanical no-citation check [COMPLETED]

**Goal**: stand up `BimodalLib/ProofMode/<Fragment>/` to the `BimodalLib/Countermodels/<Fragment>/`
precedent, with a build-time check that no script cites its own reference proof.

**Tasks**:
- [x] Create `BimodalLib/ProofMode/Boolean/`, `ModalBoolean/` and `ModalTemporalBoolean/`, each
      with its own `README.md` carrying a `Last verified: <date>` line, following the
      `BimodalLib/Countermodels/Boolean/README.md` shape. *(completed, plus
      `BimodalLib/ProofMode/README.md` for the tree itself.)*
- [x] Create the three entry modules as empty-but-building skeletons with copyright headers:
      `Boolean/Base.lean`, `ModalBoolean/Base.lean`, `ModalTemporalBoolean/Perpetuity.lean`.
      *(completed. Each imports exactly its own fragment's registration module —
      `BimodalLib.Theorems.{Boolean,ModalBoolean,ModalTemporalBoolean}.Base`, confirmed per entry
      by grepping the `register_theorem` line of all 19 — plus the emitters and the proof mode.)*
- [x] Create `BimodalLib/ProofMode/Complete.lean` importing every entry module, as
      `BimodalLib/Countermodels/Complete.lean` does, and put the whole set's build invariants
      there. *(completed on that precedent's shape: an environment walk, a `logInfo` count, and a
      `throwError` naming every offender.)*
- [x] Implement the no-citation check in `Complete.lean`: for each script, assert that its
      elaborated value's `getUsedConstants` set contains neither the paired reference declaration
      nor any declaration under `FormalSystem.Theorems.Perpetuity` that restates it. The research
      measured this separating the two cases cleanly — honest script 7 constants with the
      reference absent, `reprove X as Y := X` 2 constants with the reference present — and
      measured that the citing form otherwise compiles with no error and no warning. *(completed
      as `reproofCitationViolations`. The paired statement is read off the script's own
      `ReproofEntry` row rather than matched by name, so a rename cannot slip past it. The banned
      namespace is deliberately `FormalSystem.Theorems.Perpetuity` and not all of
      `FormalSystem.Theorems`: the mode's tactics assemble proved rules that are themselves free
      to cite the derived-theorem library, so the wider ban would reject honest scripts for what
      their tactics emit rather than for what their authors wrote. That reasoning is recorded in
      the module.)*
- [x] Add a negative control: a deliberately citing script, asserted to be *rejected* by the
      check, so a check that silently stopped firing cannot pass as green. *(completed as
      `assert_reference_citation`, which fails the build unless the named declaration cites.
      Measured on landing: `negative control fires:
      BimodalLib.ProofMode.NegativeControl.perpetuity1Citing cites
      [FormalSystem.Theorems.Perpetuity.perpetuity1]`. Both commands call the one predicate, so
      the control tests the check that runs rather than a reimplementation; the positive sweep
      skips that one declaration by a named constant, so the exemption is a line somebody has to
      write.)*
- [x] Add an explicit import line per new module to the hand-maintained `BimodalLib.lean`, in its
      existing alphabetical order (`mk_all --check` covers `FormalSystem` only). *(completed: four
      lines, after `BimodalLib.ProofFragment` and before `BimodalLib.Registry`.)*

**Honest limit of the green at this phase.** The positive sweep logs `checked 0 proof-mode
script(s)`, because the entry modules are skeletons until the next phases. What this phase
establishes is that the check fires on a citing declaration and that the tree builds; that it
*passes* over honest scripts is first evidenced in the fragment phases.

**Timing**: 2.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: the phase adds modules to a library root whose dependents are
`BimodalLib.lean` and `BimodalLib/ProofMode/Complete.lean`, so
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` plus
`bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` covers the enumerated set.

**Files to modify**:
- `BimodalLib/ProofMode/Complete.lean` - aggregator, the no-citation check, the negative control
- `BimodalLib/ProofMode/README.md` - the tree's own README
- `BimodalLib/ProofMode/Boolean/README.md` - fragment directory README
- `BimodalLib/ProofMode/Boolean/Base.lean` - fragment entry module skeleton
- `BimodalLib/ProofMode/ModalBoolean/README.md` - fragment directory README
- `BimodalLib/ProofMode/ModalBoolean/Base.lean` - fragment entry module skeleton
- `BimodalLib/ProofMode/ModalTemporalBoolean/README.md` - fragment directory README
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` - fragment entry module skeleton
- `BimodalLib.lean` - one import line per new module
- `BimodalLib/README.md` - the `ProofMode/` module row, and a refreshed `Last verified` date *(undeclared at plan time; `readme-lint.sh` reports the parent directory's own README stale once a subdirectory lands)*
- `BimodalLib/Diagnostics/README.md` - refreshed `Last verified` date after Phase 3's edit *(undeclared at plan time, same mechanism)*

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` succeeds
  with no warning.
- The negative control fires: the deliberately citing script is rejected by the no-citation check.
  This is asserted directly, not inferred from the honest scripts passing.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no finding naming any
  path this phase created. Measured at `9c150fa0b`: not measured for this root set, so the
  criterion is scoped to this phase's own paths rather than stated as a repo-wide absolute.
- `bash scripts/check-copyright-headers.sh` and `bash scripts/check-header-attribution.sh` report
  no finding naming any path this phase created.

---

### Phase 6: Run A, Boolean fragment [COMPLETED]

**Goal**: land B1–B6 as run-A scripts with a diagnostic record each.

**Tasks**:
- [x] Write the six scripts into `BimodalLib/ProofMode/Boolean/Base.lean`, each as
      `reprove <entry> as <name> := by intro fc …; <script>`, using only run-A rules. Open with
      `intro fc φ` and go straight to `lintro` — never `lstart`, which lints as a no-op on a
      closed statement and fails CI under `--wfail`. *(completed; no script uses `lstart`, and
      the module records why.)*
- [x] Emit a `#reprove_record` for each, with one of the four outcomes and, unless
      `closed_by_rules`, one of the six failure classes. Pass `failure` as a **string literal**
      (`failure "none"`); the bare `none` form the reference page's prose suggests is a parse
      error. *(completed. The emitter refuses `failure "none"` against
      `closed_with_leaf_automation`, which is the schema's rule and not a defect, so B5 and B6
      carry `missing_rule`: the mode's own rule set has no rule that closes a classical
      propositional leaf, which is the honest reading of why automation was reached for.
      `automation_too_weak` would be the wrong class — the automation worked.)*
- [x] Emit a `#compare_record` for each, resolving the reference by fully-qualified name.
      *(completed; all six keyed to their registered statements, `fragment` and
      `statement_fragment` both `Boolean`, no `unregistered` value anywhere.)*
- [x] For B2, B4 and M1-style zero-denominator rows, confirm the Phase 3 refusal fires rather than
      a silent null, and record the entry as a measured loss with its own figures. *(deviation:
      altered — **B4 is not a zero-denominator row**, as the derived figures showed (`casesRule`
      measures 1, not 0), so only B2 is one in this fragment. B2's record carries
      `hand_proof_length: 0`, `length_ratio: null`, `reference_kind: "hand"` and is read as the
      loss it is. On the "refusal" wording see the Phase 3 annotation: the plan's two bullets on
      this are mutually inconsistent and were resolved in favour of the amended invariant.)*
- [x] Record, per entry, which of the two runs it belongs to, as the description requires.
      *(completed: every script in this module is run A, stated in the module docstring, and run
      B lands in a separately namespaced section in a later phase.)*

**Measured result for the fragment, script against hand in tactic invocations:**

| # | entry | script | hand | ratio | outcome |
|---|---|---|---:|---:|---|
| B1 | `identity` | 3 | 5 | 0.6 | **win** |
| B2 | `lceImpThm` | 4 | 0 | null | **loss** (zero denominator) |
| B3 | `pairing` | 6 | 2 | 3.0 | **loss** |
| B4 | `casesRule` | 9 | 1 | 9.0 | **loss** |
| B5 | `classicalMerge` | 10 | 1 | 10.0 | **loss** |
| B6 | `em` | 2 | 2 | 1.0 | tie |

Aggregate **34 against 11**, a 3.1× loss: one win, one tie, four losses. The cause is visible in
the table and is structural rather than a defect in any one script: a hand proof here reaches a
term-level combinator in one or two invocations, where the script must walk the same proof
structurally. `casesRule` is the clearest case — one `exact` against a nine-step case split.

**Two coverage findings for the report's missing-rule list, measured here:**

- `lleft`/`lright` **cannot be exercised anywhere in run A**, which the plan's own rule-coverage
  check does not notice. They introduce a disjunction *goal*, and the only selected entry with a
  disjunctive goal is B6 `em`, which cannot be proved by choosing a side. This joins `lstart` as
  a rule with no home in the selection, for the same kind of reason: the selection's shape, not
  the rule's.
- The schema's own rule forces a failure class onto every leaf-automation close, and none of the
  six available classes names "the mode has no rule for this leaf, and automation is the right
  answer". `missing_rule` is the closest and is what B5 and B6 carry, but it reads as a defect
  where the measurement is a design boundary.

**Timing**: 2 hours

**Depends on**: 3, 5

**Verification Tier**: local

**Tier Justification**: the edit is confined to one new module plus its generated index row, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib.ProofMode.Boolean.Base`
is the single check that elaborates it.

**Scope Hypothesis** *(discharged — for all 19 entries, not only this fragment; see the corrected
`Ref` column under `## The Selection, Fixed`)*: this plan asserts, from a plan-time measurement,
that B2 and B4 have term-mode reference proofs (5 and 7 non-blank lines) while B1, B3, B5 and B6
have tactic-mode ones (9, 13, 24 and 10). That measurement came from a short-name regex sweep over
`FormalSystem/**/*.lean`, which cannot distinguish two declarations sharing a short name — the
known instance is `boxToFuture`, which resolves under both `Theorems.Perpetuity` and
`Theorems.ProofMode.ModalTemporalBoolean`. The implementer confirms each entry's reference mode
and length by resolving the **fully-qualified** registry name through `getConstInfo` and reading
its declaration range, and corrects the table above where the plan-time figure disagrees. A
disagreement is a corrected figure, not a blocker.

**Files to modify**:
- `BimodalLib/ProofMode/Boolean/Base.lean` - the six run-A scripts and their records
- `BimodalLib/Diagnostics/Emit.lean` - the length unit's source search path extended with the package's own roots *(undeclared at plan time, and a genuine blocker: `LEAN_SRC_PATH` is set by `lake env`, which a probe uses, but NOT by `lake build`, which invokes `lean` per module with `LEAN_PATH` alone. Every hand-side length therefore failed with "no source file for module" on the first real build. The working directory and `Tests` are appended to whatever the environment supplies.)*
- `BimodalLib/INDEX.md` - declared because every `reprove` row moves its `## Second proofs` count (`BimodalLib/Index.lean:297`); regenerated once in Phase 12, since the detecting check is not commit-blocking

**Verification**:
- All six scripts elaborate and compile; the build reports no warning under `--wfail`.
- Each of the six emits a well-formed `#reprove_record` and `#compare_record`, keyed to its paired
  registry row — no `unregistered` value in any of `statement`, `fragment`,
  `statement_fragment`.
- B6 (`em`) records outcome `closed_with_leaf_automation`. This is the measurement Phase 2 exists
  to make possible, re-confirmed here on a committed script rather than a probe.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 for this phase's commit. Absolute,
  because it is green at `9c150fa0b` (MISMATCH_COUNT=0) and `BimodalLib` is outside its
  `LEAN_SRC_ROOTS`, so a `BimodalLib`-only `.lean` edit is a green no-op for the blocking
  pre-commit hook.

---

### Phase 7: Run A, ModalBoolean fragment [COMPLETED]

**Goal**: land M1–M5 as run-A scripts with a diagnostic record each.

**Tasks**:
- [x] Write the five scripts into `BimodalLib/ProofMode/ModalBoolean/Base.lean`, run-A rules only.
      *(completed; all five elaborated and compiled on the first build attempt, no `lstart`
      anywhere, and every one closed `closed_by_rules` — this fragment needed no leaf automation
      and so carries no failure class.)*
- [x] M3 must exercise `lmodal_intro … keeping` (`lmodalIntroKeeping`) and M4 the plain
      `lmodal_intro possibility` path, which takes no scoped hypothesis list — these are distinct
      declarations and the gate measures both. *(completed; M3's `distinct_tactics` records
      `lmodal_intro` over the `keeping` form at 4 invocations, M4's over the `possibility` form at
      4.)*
- [x] M5 must exercise `lunfold`/`lfold` on `◇` as `¬□¬`, and the record must report views-tier and
      derivation-tier usage separately, as the description requires. *(completed with
      `lunfold diamond at h`. The separation is carried by the record's own `distinct_tactics`
      field, which names every tactic the script invoked, so the views-tier invocation is
      distinguishable from the derivation-tier ones without a second measurement: M5 records
      `["intro","lintro","lunfold","lapply","lmodal_intro","lexact"]`. `lfold` is not exercised —
      every views step needed here reads `◇` outward, never inward.)*
- [x] Emit `#reprove_record` and `#compare_record` per entry, with the outcome, the failure class
      where applicable, and the run membership. *(completed; all five keyed to their registered
      statements, `fragment` and `statement_fragment` both `ModalBoolean`, no `unregistered`
      value anywhere. Run membership is stated once in the module docstring, as in Phase 6.)*

**Measured result for the fragment, script against hand in tactic invocations:**

| # | entry | script | hand | ratio | outcome |
|---|---|---:|---:|---:|---|
| M1 | `boxToPresent` | 3 | 0 | null | **loss** (zero denominator) |
| M2 | `diamond4` | 8 | 16 | 0.5 | **win** |
| M3 | `modal5` | 4 | 6 | 0.666 | **win** |
| M4 | `tBoxToDiamond` | 4 | 12 | 0.333 | **win** |
| M5 | `modalDualityNeg` | 9 | 5 | 1.8 | **loss** (8 without the mandated views step) |

Aggregate **28 against 39**: three wins, two losses, and the fragment's only non-comparable row
is M1, whose denominator is zero. This fragment runs the other way from the Boolean one, and the
reason is visible in the table: where a Boolean hand proof reaches a term-level combinator in one
or two invocations, a modal hand proof assembles axiom instances and necessitations by hand, and
the mode's scope rules are exactly what collapses that work. The running total over 11 entries is
**62 script against 50 hand** — still a loss in aggregate, four wins and one tie against six
losses, with three of the losses against a denominator of zero.

**Three findings for the report's missing-rule list, measured here:**

- **`lmodal_cases` cannot be exercised anywhere in run A, and M2 is not its home** — a correction
  to this plan's own `### Rule coverage check`, which assigns it there. `lmodal_cases` is the
  tactic entry to `diamondConsequence` (`◇A`, `□(A → B)` ⊢ `◇B`): it strips the goal's own `◇` and
  leaves the body obligation `[A] ⊢ B`. Measured directly on M2's goal: `lmodal_cases h as hEvent`
  leaves `[◇φ] ⊢ φ`, and `◇φ → φ` is not valid; `keeping [h]` only widens that to
  `[◇φ, ◇◇φ] ⊢ φ`. The rule serves exactly the case where the goal's `◇` body follows from the
  cited fact's `◇` body at one alternative, and a `◇` **collapse** is the one shape that is not of
  that form. This joins `lstart` and `lleft`/`lright` as a run-A rule the fixed selection does not
  exercise, for the same kind of reason — the selection's shape, not the rule's. Whether any
  Perpetuity entry reaches it is for Phases 8–9 to settle; a probe on P4's shape
  (`(▽φ).diamond.imp φ.diamond`) leaves `[▽φ] ⊢ φ` under the same stripping, so it should not be
  assumed.
- **The views tier earns no invocation anywhere in this fragment.** `lintro` and `lapply` see
  through `Formula.diamond` and `Formula.neg` to the underlying implication unaided — measured, not
  supposed — so every place a views step looked necessary it was not. M2 closes in 8 without one;
  M5, the entry the selection *fixes* as the views-tier row, closes in 8 without one against 9
  with. M5 keeps its `lunfold diamond at h` because a mandated row that exercises nothing measures
  nothing, and both figures are reported. What the tier measures here is one invocation spent and
  none saved. Whether it earns its place at all is left to the temporal fragments, where `◇` is not
  the only derived operator in play.
- **M1 is a third zero-denominator row and `lmodal_use` has no other home.** `boxToPresent` is one
  axiom application, so any script loses; the fragment's minimal modal row is therefore
  unwinnable by construction, and `lmodalUse` is exercised only there and at M4's leaf.

**Timing**: 2 hours (actual: ~1 hour; the Boolean fragment's precedent and
`Tests/BimodalTest/Automation/ProofMode/ModalTest.lean`'s acceptance examples supplied every
tactic form, so no iteration loop was needed)

**Depends on**: 3, 5

**Verification Tier**: local

**Tier Justification**: the edit is confined to one new module, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib.ProofMode.ModalBoolean.Base`
is the single check that elaborates it.

**Files to modify**:
- `BimodalLib/ProofMode/ModalBoolean/Base.lean` - the five run-A scripts and their records
- `BimodalLib/INDEX.md` - declared for the same `## Second proofs` coupling as Phase 6

**Verification**:
- All five scripts elaborate and compile with no warning under `--wfail`.
- Each emits a well-formed record pair keyed to its paired registry row.
- M5's record reports views-tier usage distinctly from derivation-tier usage.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 for this phase's commit.

**Verification performed** (all four criteria met):
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
  BimodalLib.ProofMode.ModalBoolean.Base` → `exit_status=0`, 760 jobs, no warning under `--wfail`.
- All five record pairs emitted and well formed; `statement`, `fragment` and `statement_fragment`
  carry real values on every one, no `unregistered`.
- M5's `distinct_tactics` names `lunfold` beside the derivation-tier tactics, which is the
  separation the criterion asks for.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`.
- Additionally, `-- build BimodalLib.ProofMode.Complete` → `exit_status=0` and logs
  `checked 11 proof-mode script(s) for reference citation` with the negative control still
  firing. This is the first positive evidence for the no-citation check, which Phase 5 could only
  establish negatively (`checked 0`), and it covers the three entries in this fragment that
  reprove `FormalSystem.Theorems.Perpetuity` declarations — exactly the namespace the check bans.

**Batch-gate deferral, as the dispatch directs**: the narrowing form run was
`bash .claude/scripts/verify-touched.sh --task-dir <this task>
BimodalLib/ProofMode/ModalBoolean/Base.lean`. It resolved `SELECT: (none)` and classified that
path **OWED** (no map row, no class row), so the NO APPLICABLE NARROWING FORM condition holds: the
path is reached by no declared suite map, the owed row is recorded undischarged in
`records/full-sweep-owed.jsonl`, and the complete gate set is deferred to the once-per-batch close
(`verify-deploy.sh`), never forgiven. The fallback `--cost-class free` battery it ran exits 1 on 5
NEW failures, all under `.claude/scripts/tests/` and none reachable from a `BimodalLib` `.lean`
edit; the cause was established directly rather than assumed —
`bash .claude/scripts/tests/test-task-lookup-lib.sh` reports
`task-lookup-lib.sh not found (mode=source-store): agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`,
i.e. the deployed/source-store skew this dispatch's own banner flagged for the `core` extension.
Pre-existing and branch-wide, outside this phase's edit scope.

---

### Phase 8: Run A, Perpetuity P1–P4 and P7 [COMPLETED]

**Goal**: land the first five Perpetuity scripts, including four of the six mandated principles.

**Tasks**:
- [x] Convert the existing P1–P4 acceptance scripts from the deduction form
      (`example : [A.box] ⊢[fc] A.always := by lstart hb; …`) to the registered closed statement,
      replacing `lstart`'s naming of a context hypothesis with an `lintro`. The research confirmed
      both conversions it tested compile through `reprove`, at 4 and 5 invocations. *(completed;
      all four converted unchanged apart from the opening, all `closed_by_rules`, and the research's
      two figures reproduce exactly — P1 at 4 and P3 at 5.)*
- [x] Write P7 (`boxToFuture`) with the plain core `ltemporal_intro future`, no `keeping` — the
      one entry that exercises `ltemporalIntro` rather than `ltemporalIntroKeeping`.
      *(deviation: altered — **the plain core form cannot prove it**, measured:
      `ltemporal_intro future using []` on P7's goal leaves `⊢[fc] φ` with an empty context,
      because the core form selects only facts already headed by the scope's own operator and so
      drops the `□φ` premise. The script uses the `keeping` form. What the entry measures is
      therefore not what it was selected to measure, and that is the finding below rather than a
      silent substitution: `ltemporalIntro` joins `lstart`, `lleft`/`lright`, `lmodalCases` and
      `lsometimesCases` as a run-A rule the selection does not exercise.)*
- [x] Emit `#reprove_record` and `#compare_record` per entry, with run membership. *(completed;
      all five keyed to their registered statements, `fragment` and `statement_fragment` both
      `ModalTemporalBoolean`, no `unregistered` value. Run membership stated once in the module
      docstring.)*
- [x] Treat the acceptance tests' own recorded figures as a head start, **not** as the gate's
      figures: they measure a different statement form. Re-measure each. *(completed, and the
      bullet paid off: the offset is exactly one invocation per entry, systematically, because
      `lstart h` becomes `intro fc φ` plus `lintro h`. The acceptance table's P1 3, P2 5, P3 4 and
      P4 8 are 4, 6, 5 and 9 here.)*

**Measured result for the group, script against hand in tactic invocations:**

| # | entry | script | hand | ratio | outcome |
|---|---|---:|---:|---:|---|
| P1 | `perpetuity1` | 4 | 4 | 1.0 | tie |
| P2 | `perpetuity2` | 6 | 2 | 3.0 | **loss** |
| P3 | `perpetuity3` | 5 | 4 | 1.25 | **loss** |
| P4 | `perpetuity4` | 9 | 8 | 1.125 | **loss** |
| P7 | `boxToFuture` | 4 | 3 | 1.333 | **loss** |

Aggregate **28 against 21**: one tie, four losses, no win. The cause is structural and is the
gate's central measurement rather than an artefact of any script: these hand proofs are short in
this unit *because they compose each other* — `perpetuity2`'s body is two invocations because it
is `perpetuity1` contraposed, `perpetuity4`'s is eight because it rests on `perpetuity3` — while a
script may cite none of them and must rebuild the composed structure every time. The mode is being
compared against a library that has already factored its own work. The running total over 16
entries is **90 script against 71 hand**: four wins, two ties, ten losses.

**Three findings for the report, measured here:**

- **`lsometimes cases` has no run-A home, for a sharper reason than a missing entry shape.** On
  P2's goal the three branches do open, and the present one closes in two invocations
  (`lmodal_intro possibility`, `lexact hNow`). The past and future branches hand back
  `hPast : φ.somePast` and `hFuture : φ.someFuture`, and `Formula.somePast φ` is `⊤ S φ` — a
  *since* formula, not an implication — so `lapply hPast` is refused outright
  (`lapply conclusion does not match the goal`, measured). The only rules that eliminate a `snce`
  or `untl` formula are `lsince`, `luntil` and the `expand`/`contract` family, and **every one is
  run B**. This is a different class from the `lmodalCases` finding: not a selection with no entry
  of the right shape, but a run-A rule two of whose three branches run A cannot discharge. It is
  also the first finding that touches the gate's own ruling, because the rule is a hard dependency
  (task 946) whose usability turns out to rest on the excluded set.
- **The plain core `ltemporalIntro` cannot close P7, so the admitted declaration is load-bearing
  rather than cosmetic.** Without `ltemporalIntroKeeping`, P1, P3, P4 and P7 all record
  `not_closed` — four of the eight Perpetuity rows and three of the four mandated principles in
  this group. This is the measurement the `## Decisions` admission was granted on, and it now has
  evidence instead of an argument.
- **`lake build` with no target does not surface the `Complete.lean` sweep output.** The
  aggregator's `logInfo` lines appear only when that module is itself re-elaborated, so a cached
  full build reports nothing and a reader cannot tell a green sweep from a skipped one. Phase 11's
  one-command sweep must force the aggregator rather than rely on a plain build. Measured here:
  the full build logged no sweep line, and a `touch` plus a scoped build of
  `BimodalLib.ProofMode.Complete` logged `checked 16 proof-mode script(s) for reference citation`.

**Timing**: 2.5 hours (actual: ~45 minutes; the acceptance scripts converted without a single
tactic change beyond the opening)

**Depends on**: 3, 5

**Verification Tier**: local

**Tier Justification**: the edit is confined to one new module, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity`
is the single check that elaborates it.

**Files to modify**:
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` - the P1–P4 and P7 run-A scripts and their records
- `BimodalLib/INDEX.md` - declared for the same `## Second proofs` coupling as Phase 6

**Verification**:
- All five scripts elaborate and compile with no warning under `--wfail`.
- The existing acceptance tests in
  `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` still pass **unchanged** —
  the description requires this and no task in this plan edits that file.
- Each emits a well-formed record pair keyed to its paired registry row.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 for this phase's commit.

**Verification performed** (all four criteria met):
- `-- build BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity` → `exit_status=0`, no warning;
  and the phase-end full `lake build` → `exit_status=0`, 3029 jobs, zero `error:`, zero
  `warning:`, with the touched module's `.olean` newer than its source.
- The acceptance tests in `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`
  pass unchanged: that file is untouched by this phase and is built by the same full build, which
  is green.
- All five record pairs emitted and well formed; no `unregistered` value in any of `statement`,
  `fragment`, `statement_fragment`.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`.
- Additionally, a forced scoped build of `BimodalLib.ProofMode.Complete` logs
  `checked 16 proof-mode script(s) for reference citation` with the negative control still firing
  and no violation — the no-citation check now passes over all five of this group's scripts, every
  one of which reprove's a `FormalSystem.Theorems.Perpetuity` declaration, the exact namespace the
  check bans.

**Batch-gate deferral, as the dispatch directs**: the narrowing form run was
`bash .claude/scripts/verify-touched.sh --task-dir <this task>
BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`, which again resolved `SELECT: (none)`
and classified the path **OWED**, so the NO APPLICABLE NARROWING FORM condition holds exactly as
in Phase 7: the owed row is recorded undischarged in `records/full-sweep-owed.jsonl` and the
complete gate set is deferred to the once-per-batch close (`verify-deploy.sh`), never forgiven.
The fallback battery exits 1 on 4 NEW failures, all under `.claude/scripts/tests/` and all the
same pre-existing `core`-extension deploy/source-store skew established in Phase 7. One of
Phase 7's five (`test-stall-reprompt-wiring.sh`) passed on this run, which is itself evidence
these are concurrency-sensitive sibling artefacts rather than anything this phase caused.

---

### Phase 9: Run A, Perpetuity P5, P6 and P8 [COMPLETED]

**Goal**: land the two remaining mandated principles and the `▽`-introduction entry — the three
hardest rows, and the ones the verdict is most sensitive to.

**Tasks**:
- [x] Write P5 (`perpetuity5`). Its reference is term-mode, so its `hand_proof_length` is 0 and
      the Phase 3 refusal fires; record it as a measured loss on body-only, with the closure
      figure reported beside it as a separately labelled second number. *(completed; 15
      invocations, `hand_proof_length: 0`, `length_ratio: null`, `reference_kind: "hand"`,
      `closed_by_rules`. Read as the loss it is, with the plan's 176-line closure figure reported
      beside it in the module and neither figure reported alone.)*
- [x] Write P6 (`perpetuity6`), the longest script in the selection, measured at 43 lines and 29
      tactic invocations against an 86-line reference. *(completed, and **both variants were
      measured**. The acceptance script converts at 30 invocations with three raw term-mode escapes
      elaborating to 771; an escape-free rewrite of the same proof lands at **34** against a derived
      reference of 7, ratio 4.857, outcome `closed_with_leaf_automation`, failure `missing_rule`,
      **escape 0**. Run A reports the escape-free one, because an escape is by definition outside
      the rule set the gate measures and reporting the shorter variant would report a figure the
      measured rules did not produce. See the escape finding below.)*
- [x] Write P8 (`bridge1`), exercising `lsometimes … using` (`lsometimesIntro`) — the only `▽`
      introduction in the selection — plus `lunfold`/`lfold` in a temporal setting. *(deviation:
      altered — **it exercises neither**, and the reason is in the statement rather than the
      script: `bridge1`'s conclusion is reached by *refuting* `□△φ`, so no time has a witness for
      `▽¬φ` in hand, and a `▽` introduction is exactly a witness rule. Measured:
      `lmodal_intro possibility` reduces the goal to `▽φ.neg` with only `h : ¬□△φ` available, and
      `lsometimes present using` then wants a `φ.neg` nothing supplies. The script contraposes
      instead, at 9 invocations against 4, with two propositional leaves taken by the closer —
      `closed_with_leaf_automation`, `missing_rule`.)*
- [x] Emit `#reprove_record` and `#compare_record` per entry, with run membership, and record for
      each whether a term-mode escape was needed and its size. *(completed. P5 and P8 escape 0;
      P6 escape 771, measured rather than estimated — see the method note below.)*

**Measured result for the group, script against hand in tactic invocations:**

| # | entry | script | hand | ratio | outcome | escape |
|---|---|---:|---:|---:|---|---:|
| P5 | `perpetuity5` | 15 | 0 | null | `closed_by_rules` | 0 |
| P6 | `perpetuity6` | 34 | 7 | 4.857 | `closed_with_leaf_automation` | 0 |
| P8 | `bridge1` | 9 | 4 | 2.25 | `closed_with_leaf_automation` | 0 |

**The escape clause is answered by measurement rather than by silence, and it is satisfied.** No
entry in run A needs a term-mode escape. P6 was the only candidate and does not need one: all
three of its bridging steps fall to one pattern applied three times — take the scope operator off
the fact with `ltemporal_intro … using`, then hand the propositional leaf to `lclose`. The cost is
four invocations of length, not an escape.

The escape variant was measured too, so the clause is answerable either way, and this is the
figure a reader should be able to check: had it been reported, it would have **failed** the clause
outright — its three escapes elaborate to 271, 339 and 161, **771** in total, against a reference
proof whose entire elaborated value is **230**, so even its largest single escape exceeds the whole
original. *Method, stated because the field is caller-supplied by design:* each escape term was
elaborated in its own position by a one-off `elab` tactic reading `Expr.sizeWithoutSharing` after
`instantiateMVars`, and the reference figure by the same function over `perpetuity6`'s own
`ConstantInfo.value?`. One function, both sides, the same discipline the length unit rests on.

**This correction was made because the escape figure would otherwise have decided a clause
wrongly.** The first landed P6 was the escape variant, and on it the gate would have read as
failing all three clauses. It fails two.

**Whole selection, 19 entries: 148 script against 82 hand.** A 1.80× loss; four wins (B1, M2, M3,
M4), two ties (B6, P1), thirteen losses, three of them against a denominator of zero. The hand
aggregate reproduces the 82-invocation bar this plan fixed in advance, which is the check that
both sides were measured in one unit. Outcomes: fifteen `closed_by_rules`, four
`closed_with_leaf_automation`, no `closed_with_term_escape`, no `not_closed` — **every entry
closed**. The mode is adequate in reach and inadequate in the one thing this gate measures.

**Two of the three GO clauses fail and the third is satisfied**: shorter in aggregate — **no**, 148
against 82; shorter for a clear majority — **no**, 4 of 19; no escape longer than its original —
**satisfied**, run A needs no escape anywhere. The verdict Phase 12 must record is **RE-PLAN**,
which the Rollback section states is a successful completion of this task rather than a failure,
and it must be recorded as resting on the two length clauses rather than on the escape clause.

**Two further findings, measured here:**

- **`lsometimesIntro` has no run-A home, and `lfold` now has none at all.** P8 was the only entry
  assigned the `▽` introduction and the only remaining entry assigned `lfold`; it exercises
  neither, and M5 had already closed without `lfold`. Seven run-A rules are now measured as
  unexercised by the fixed selection: `lstart`, `lleft`, `lright`, `lmodalCases`,
  `lsometimesCases`, the plain core `ltemporalIntro`, `lsometimesIntro`, plus `lfold`.
- **The `△` and `▽` scope kinds do not exist in the core `ltemporalIntro` at all** — stronger than
  the Phase 8 finding, which was only that the core form drops its premises. Measured:
  `ltemporal_intro always using [hinner] as hnn` is refused with ``expected `future` or `past` ``,
  and the identical line compiles the moment an empty `keeping []` is added. So `always` is
  reachable only through `ltemporalIntroKeeping`, and seven of the eight Perpetuity entries rest
  on the one declaration admitted from the excluded merge. The admission is not a convenience:
  without it this fragment is unmeasurable, which is exactly the ground the `## Decisions` ruling
  granted it on.

**Timing**: 2.5 hours (actual: ~1.5 hours, most of it measuring the escape rather than writing
the scripts)

**Depends on**: 8

**Verification Tier**: local

**Tier Justification**: the edit extends the one module Phase 8 created, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity`
is the single check that elaborates it.

**Files to modify**:
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` - the P5, P6 and P8 run-A scripts and their records
- `BimodalLib/INDEX.md` - declared for the same `## Second proofs` coupling as Phase 6

**Verification**:
- All three scripts elaborate and compile with no warning under `--wfail`.
- P5's record carries `hand_proof_length: 0` with `length_ratio` null **and** the amended null rule
  satisfied, so the null cannot read as "unmeasured"; its body-only and closure figures are both
  recorded.
- Where any entry needed a raw term-mode escape, its escape size is recorded, since the GO
  criterion turns on no escape exceeding its original.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 for this phase's commit.

**Verification performed** (all four criteria met):
- `-- build BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity` → `exit_status=0`, no warning;
  phase-end full `lake build` → `exit_status=0`, 3029 jobs, zero `error:`, zero `warning:`.
- P5's record carries `hand_proof_length: 0`, `length_ratio: null`, `reference_kind: "hand"`, so
  the null is told apart from the `extracted` case by the two fields the schema uses for exactly
  that, and `CompareRecord.lengthRatioWellFormed` is asserted at the emit site. Its closure figure
  is reported beside it in the module.
- P6's escape size is recorded as 0, because the landed run-A script needs no escape; the escape
  variant's measured figure (771) and its measurement method are recorded beside it, against the
  reference's own elaborated value (230), so the clause is answerable from the page rather than
  merely populated — and answerable in the direction the measurement actually went.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`.
- Additionally, a forced scoped build of `BimodalLib.ProofMode.Complete` logs
  `checked 19 proof-mode script(s) for reference citation` — the whole selection — with the
  negative control still firing and no violation. P6 is the sharpest test the check has: its
  escapes cite `FormalSystem.Theorems.{ProofMode,Combinators,Propositional}` and
  `Theorems.alwaysNecessitation`, and it takes its double contraposition from `Propositional`
  precisely because `Perpetuity/` carries a same-shaped `doubleContrapose` it may not cite.

**Batch-gate deferral, as the dispatch directs**: same narrowing form, same resolution — the
touched path classified **OWED** under NO APPLICABLE NARROWING FORM, the owed row recorded
undischarged in `records/full-sweep-owed.jsonl`, the complete gate set deferred to the
once-per-batch close (`verify-deploy.sh`), never forgiven. The fallback battery exits 1 on the
same 4 NEW pre-existing `core`-extension deploy-skew failures under `.claude/scripts/tests/`.

---

### Phase 10: Run B, the same selection under the excluded rule set [COMPLETED]

**Goal**: produce the second run's figures, reported apart from run A and resting on nothing the
verdict rests on.

**Tasks**:
- [x] For each of the 19 entries, write a run-B variant **only where an excluded rule actually
      shortens the script**; where no excluded rule applies, record that the run-B figure equals
      the run-A figure rather than duplicating the script. *(completed; all 19 attempted, two
      variants written — P6 at 33 against run A's 34, P8 at 8 against 9 — and the other seventeen
      recorded `=` with a per-entry reason in the module's run-B disposition table.)*
- [x] Permit the full run-B list: `lrewrite`, `lsimp only`, the `a7be7db65` temporal declarations,
      the `lprogress` forms, and the `TemporalZTime` tactics. *(completed; the two variants use
      `lsimp only`, and the temporal half is recorded as attempted and reasoned rather than
      untried — see the finding below.)*
- [x] Keep the run-B scripts in their own namespace or module section so no run-B declaration can
      be mistaken for a run-A one by the sweep or the no-citation check. *(completed: namespace
      `BimodalLib.ProofMode.ModalTemporalBoolean.RunB`, under a `## Run B` section heading.)*
- [x] Emit a `#reprove_record` and `#compare_record` per run-B variant, tagged with its run
      membership. *(completed; both pairs emitted and keyed to their registry rows, run membership
      carried by the namespace and stated in the section docstring.)*

**Measured result: the excluded rules save two invocations across the whole selection — 148
against 146.** Two measurements fix why, and the second is the one worth carrying forward:

1. **`lsimp only [doubleNegationIff]` does collapse `¬▽¬φ` to `△¬¬φ` in one invocation**, where
   run A needs an `lhave` and an `lclose`. That is the whole of what the rewriting tactics buy on
   this selection, and it is bought twice — at P6's first bridge and at P8's.
2. **Neither `lrewrite` nor `lsimp` can reach inside an `△` scope at all.**
   `FormalSystem/Tactic/FormulaPositions.lean`'s `positionNames` registers argument positions for
   `imp`, `and`, `or`, `neg`, `box`, `diamond`, `allFuture`, `allPast`, `someFuture`, `somePast`,
   `next`, `prev`, `untl` and `snce` — and for neither `always` nor `sometimes`. Measured:
   `lsimp only [doubleNegationIff] at h` against `h : △¬¬φ` is refused with
   `lsimp made no decreasing change with the supplied rules`. Every remaining bridge in the
   Perpetuity fragment is a step *inside* an `△` scope, which is exactly where the tier cannot go.

**So the comparison M17 defines as establishing the rewriting tactics' worth cannot establish it
on this selection**, because the selection is about the one operator pair their position table does
not cover. That is a fact about the comparison, not a verdict on the tactics, and it is owed to the
report and to M17's own record.

The excluded **temporal** rules shorten nothing here: the selection contains no `untl`, `snce`,
`next` or `prev` statement for them to act on. The one place they are reachable is the pair of
branches `lsometimes cases` leaves behind, which hand back `⊤ S φ` and need `lsince`/`luntil` to
eliminate — and that whole route is 13 invocations or more against P2's 6, so it cannot shorten the
script it would be used in. Recorded as attempted and reasoned from the branch states measured in
Phase 8, not as untried.

**Run B does not come close to changing the verdict**: a 1.80× aggregate loss becomes 1.78×, and
the majority count is unchanged at 4 wins of 19, because neither variant turns a loss into a win.

**Timing**: 2.5 hours (actual: ~1 hour, nearly all of it probing which excluded rules reach
anything in this selection)

**Depends on**: 6, 7, 9

**Verification Tier**: local

**Tier Justification**: the edits are confined to the three fragment modules already created, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` is the single
check that elaborates them.

**Scope Hypothesis**: this plan estimates that an excluded rule shortens roughly 8 to 12 of the 19
entries — the temporal and views-adjacent rows, not the Boolean ones, since `lrewrite`/`lsimp` act
on formula structure that B1–B6 barely have. The estimate is a hypothesis, not a fact. The
implementer confirms it by attempting a run-B variant for every one of the 19 and recording the
equal-figure outcome where none helps, so the count falls out of the attempt rather than being
assumed. **Nothing in this phase's task list depends on the estimate being right**, and in
particular the per-entry attempt is owed for all 19 regardless of what the count turns out to be.

*(Discharged, and the estimate was badly wrong in the direction that matters: **2 of 19**, not 8
to 12. The estimate's own reasoning was right about the Boolean rows and wrong about the temporal
ones, for a reason it could not have guessed from rule names — `always` and `sometimes` have no
registered argument position, so the rewriting tier cannot enter the scope the whole Perpetuity
fragment is about. The per-entry attempt was made for all 19 and the count fell out of it, which
is why the plan's phrasing held up even though its number did not.)*

**Files to modify**:
- `BimodalLib/ProofMode/Boolean/Base.lean` - run-B variants, separately namespaced *(not modified: no excluded rule shortens any of B1–B6, each recorded `=` with its reason)*
- `BimodalLib/ProofMode/ModalBoolean/Base.lean` - run-B variants, separately namespaced *(not modified: same, for M1–M5; M5's refusal is measured rather than assumed)*
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` - run-B variants, separately namespaced *(the only file modified: the `RunB` namespace, the two variants, and the 19-entry disposition table)*
- `BimodalLib/INDEX.md` - declared for the same `## Second proofs` coupling as Phase 6 *(regenerated once in Phase 12, as declared)*

**Verification**:
- Every run-B variant elaborates and compiles with no warning under `--wfail`.
- All 19 entries have a recorded run-B disposition — a variant with its own figures, or an
  explicit equal-to-run-A record. None is silently absent.
- The no-citation check still passes over the whole set, and its negative control still fires.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 for this phase's commit.

**Verification performed** (all four criteria met):
- Both run-B variants elaborate; the scoped build is clean and the phase-end full `lake build`
  through the guard is `exit_status=0`, 3029 jobs, zero `error:`, zero `warning:`. Six
  over-100-character lines in the first draft of the disposition table were caught by `--wfail`
  and shortened before the phase closed, which is the linter doing its job rather than a defect.
- All 19 dispositions are recorded in the module's run-B table, two as variants with figures and
  seventeen as `=` with a per-entry reason. None absent.
- A forced scoped build of `BimodalLib.ProofMode.Complete` logs
  `checked 21 proof-mode script(s) for reference citation` — 19 run A plus 2 run B — with the
  negative control still firing and no violation.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`.

**Batch-gate deferral, as the dispatch directs**: same narrowing form over this phase's single
touched path, same **OWED** resolution under NO APPLICABLE NARROWING FORM — `SELECT: (none)`, no
map row, no class row — with the owed row recorded undischarged in
`records/full-sweep-owed.jsonl` and the complete gate set deferred to the once-per-batch close
(`verify-deploy.sh`), never forgiven.

**This phase's fallback battery did not run to completion, and the reason is worth recording.** It
queued single-file behind the `specs/.gate-lock` mutex, held by a *concurrently running*
`verify-deploy` Gate 8 (`session=verify-deploy-gate8-2166852`), and emitted 480 seconds of
`gate-lock-host waiting` without starting. That Gate 8 run **is** the once-per-batch close this
directive defers the full gate set to, so the fallback was waiting on the very run that discharges
its own owed row. It was torn down rather than left blocking, which is the correct move under the
directive's NO ADDITIONAL FULL SWEEP clause: the OWED classification that constitutes the scoped
discharge was already read from the resolution summary before the lock wait began, and the
battery's own outcome is neither this phase's criterion nor new information — Phases 7, 8 and 9 ran
it to completion three times and it reported the same 4 to 5 pre-existing `core`-extension
deploy-skew failures under `.claude/scripts/tests/` each time, none of them reachable from a
`BimodalLib` `.lean` edit. The phase's own four verification criteria are met by the builds, the
record pairs, the citation sweep and `typst-sync-check.sh` above, none of which touches that
mutex.

---

### Phase 11: The one-command sweep [COMPLETED]

**Goal**: make the whole sweep re-runnable by one command, with its own dataset, its own
measured-surface pin, and a probe something actually exercises.

**Tasks**:
- [x] Write `scripts/proof-mode-adequacy-sweep.sh`, modelled on *(deviation: altered — the script
      makes one `lake env lean` per entry module plus one over the probe, not "a single `lake env
      lean` over a tracked probe". `#reprove_record`/`#compare_record` derive every length figure
      from the enclosed command's own SYNTAX, which no import carries, so the records can only come
      from elaborating a file that holds those emitter lines — and they already live in the three
      entry modules. A single-probe design would require mirroring all 21 scripts into the probe,
      and the mirror could drift from the scripts the verdict is about, which is the one defect
      class this gate exists to rule out. Everything else in this item landed as written: pin
      before measure, the sidecar's `fields` parsed from `docs/reference/diagnostics.md`, `-D`
      stamp injection, the `--json` zeroed determinism contract, the shared lock held to exit, and
      exit codes 0/1/2/3.)*
      `scripts/proof-mode-cost-baseline.sh`: a measured-surface pin checked **before** anything is
      measured; a single `lake env lean` over a tracked probe; records collected to
      `data/proof-mode-adequacy-sweep.jsonl` with a `_metadata.json` sidecar whose `fields` array
      is parsed out of `docs/reference/diagnostics.md` so page and sidecar cannot drift; stamps
      injected by `-Ddiagnostics.commit=…`; a `--json` mode zeroing the two timing fields for a
      byte-stable determinism contract; the shared `.lake/build-guard.lock` held to exit; exit
      codes 0/1/2/3.
- [x] Use a **separate** dataset path from `data/proof-mode-diagnostics.jsonl`. The baseline
      script's collector asserts its own key set against `docs/reference/diagnostics.md` in both
      directions and would fail on foreign records.
- [x] Place the probe under `specs/evidence/proof-mode-adequacy-sweep/` and add it to
      `scripts/check-evidence-probes.sh`'s `WIRED` array **in this same phase** — the one thing
      not to copy from the precedent, whose own probe is in no `WIRED` entry and in none of
      `verify-all.sh`'s checks, and is therefore exercised by nothing.
- [x] Add the sweep's own acceptance check for the `lstart` no-op warning, so that failure mode
      cannot creep back into a later script. *(deviation: altered — two further assertions were
      added in the same probe, on the plain core `ltemporal_intro`: it accepts no `always` scope
      kind, and `using [hb]` with `hb : □φ` is refused with `selected guarantee must have the
      matching G scope`. The admission of `ltemporalIntroKeeping` to run A is the single
      qualification on the verdict's rule set, so its necessity belongs in a check rather than
      only in the report's prose.)*

**Timing**: 2.5 hours

**Depends on**: 6, 7, 9

**Verification Tier**: local

**Tier Justification**: the edits are a new shell script, a new tracked probe, and one array entry,
and `bash scripts/proof-mode-adequacy-sweep.sh --json` run twice is the check that covers the
determinism contract those three together implement.

**Files to modify**:
- `scripts/proof-mode-adequacy-sweep.sh` - the sweep command
- `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean` - the tracked probe
- `scripts/check-evidence-probes.sh` - the probe's `WIRED` entry
- `data/proof-mode-adequacy-sweep.jsonl` - the sweep's own dataset
- `data/proof-mode-adequacy-sweep_metadata.json` - the sidecar
- `scripts/README.md` - the script's inventory row

**Verification**:
- `bash scripts/proof-mode-adequacy-sweep.sh` exits 0 and writes a record for every entry in both
  runs.
- Two consecutive `--json` runs produce byte-identical output, which is the determinism contract
  the precedent fixes.
- A deliberately stale pin makes the script exit 3 with "Nothing was measured", confirming the
  pin-before-measure order is real rather than decorative.
- `bash scripts/check-evidence-probes.sh` reports the new probe as wired.

---

### Phase 12: The report and the verdict [COMPLETED]

**Goal**: write `docs/development/proof-mode-adequacy-perpetuity.md`, opening with GO or RE-PLAN,
and reconcile the generated index.

**Tasks**:
- [x] Open with the verdict, explicitly GO or RE-PLAN. GO requires the run-A scripts to be shorter
      in aggregate **and** for a clear majority of entries, with no entry needing a raw term-mode
      escape longer than its original. Compute the majority from `script_length` against
      `hand_proof_length` directly, not from `length_ratio`, so the four zero-denominator rows
      count as the losses they are rather than dropping out.
- [x] State the rule-set ruling and **both** runs' figures at the top, with the verdict resting on
      run A alone — and state the `ltemporalIntroKeeping` admission there too, so a GO is never
      read as having been earned on an unqualified rule set.
- [x] State for each of the 19 entries what it tests, with its outcome, its failure class where
      applicable, its run membership, and its views-tier and derivation-tier usage separately.
- [x] Report hand-proof length body-only as the verdict's measure, with the closure figure beside
      it as a separately labelled second number, for every entry where the two differ materially —
      P5 above all.
- [x] Quote the re-pinned cost baseline, and say in the report's own words which of the gate's
      clauses that page cannot answer, so a green figure there cannot read as a green gate.
- [x] End with the missing-rule list, each item named with a proposed description. Seed it with:
      `lstart`'s unusability against a closed registered statement (`script_too_awkward`); the
      nine argument-linear view rows with no positions (`kPlus`, `kMinus`, `sometimes`, `release`,
      `trigger`, and TM⁺'s `Will`, `will`, `Could`, `could`); and a named-label form of
      `lunfold`/`lfold`. Confirm each against the sweep rather than asserting it.
- [x] State that no TM⁺ goal arose because `TheoremEntry` is `Formula`-only by type, so a clean run
      is **not** evidence that the TM⁺ propositional closer gap has closed.
- [x] Name all ten `TemporalBoolean`-filed Perpetuity lemmas, say why they are outside this gate's
      fragments, and route them to gate two (M5).
- [x] Name the five deliberately excluded in-scope Perpetuity rows as the first candidates for
      enlarging the selection.
- [x] Regenerate `BimodalLib/INDEX.md` with `bash scripts/library-index.sh` so the
      `## Second proofs` count reflects every landed row.
- [x] On RE-PLAN, give a concrete recommendation for how each downstream proof-mode task should
      change, and set `requires_user_review: true` so no downstream task is dispatched on the
      unrevised plan. *(deviation: altered — the recommendations are written against each
      downstream record's own subject rather than against its task number, per
      `.claude/rules/no-task-references-in-deliverables.md`: `docs/**` is a deliverable and a task
      number there is meaningless to a future reader. Each of the five is named by what it owns,
      so the mapping is unambiguous without an ephemeral number.)*

**Timing**: 3 hours

**Depends on**: 1, 4, 10, 11

**Verification Tier**: full

**Files to modify**:
- `docs/development/proof-mode-adequacy-perpetuity.md` - the report and its verdict
- `BimodalLib/INDEX.md` - regenerated so `## Second proofs` reflects every landed row
- `records/theorem-library.md` - the `## Evaluating the proof mode` line recording that a leaf-automation outcome needs the noncomputable route

**Verification**:
- The report exists at `docs/development/proof-mode-adequacy-perpetuity.md` and opens with an
  explicit GO or RE-PLAN.
- `bash scripts/library-index.sh --check` exits 0, with the `## Second proofs` count equal to the
  number of landed `reprove` rows.
- `bash scripts/proof-mode-adequacy-sweep.sh` exits 0 and its dataset agrees with every figure the
  report quotes — re-derived from the dataset, not from the report's own prose.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over this phase's `Files to modify` paths, with the complete gate set explicitly **deferred to
  the orchestration close** rather than invoked independently here. The complete set is still owed
  once per invocation and is not forgiven.
- Run standalone (no orchestration close to defer to), the complete gate set runs here directly:
  `bash scripts/verify-all.sh`, read **per-check**. `check-module-invariants.sh`'s aggregate exit
  is held at baseline rather than asserted green, because a concurrent sibling's in-flight edits
  are a recorded cause of that aggregate flipping on a file this task never touched.

---

## Testing & Validation

- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` succeeds with no
      warning, under the `--wfail` posture CI uses. *(`exit_status=0`, 3029 jobs, zero `error:`,
      zero `warning:`, at both the Phase 11 and the Phase 12 phase end.)*
- [x] The existing acceptance tests in
      `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` pass unchanged. No
      phase edits that file.
- [x] Every new `throwError` path added in Phases 2 and 3 has a `#guard_msgs` negative test
      asserting its message. *(23 `#guard_msgs` across `Tests/BimodalLibTest/PairingTest.lean` (4),
      `PairingNoncomputableTest.lean` (1) and `DiagnosticsTest.lean` (18).)*
- [x] The no-citation check's negative control fires: a deliberately citing script is rejected.
      *(Forced re-elaboration of `BimodalLib/ProofMode/Complete.lean`: `negative control fires:
      BimodalLib.ProofMode.NegativeControl.perpetuity1Citing cites
      [FormalSystem.Theorems.Perpetuity.perpetuity1]`, then `checked 21 proof-mode script(s) for
      reference citation` with no violation.)*
- [x] `bash scripts/proof-mode-adequacy-sweep.sh` exits 0, and two `--json` runs are
      byte-identical. *(42 records; `cmp` clean; `--pin deadbeef` exits 3 with "Nothing was
      measured".)*
- [x] `bash scripts/proof-mode-cost-baseline.sh` exits 0 against its re-pinned surface. *(75
      records; measured-surface commit `ae5f0158`, unmoved by this phase — nothing Phase 11 or 12
      touched is in that script's own `SURFACE`.)*
- [x] `bash scripts/library-index.sh --check` exits 0. *(`BimodalLib/INDEX.md is current`;
      `## Second proofs` reads 22 — 19 run-A entries, 2 run-B variants, 1 negative control.)*
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0 at every commit that stages a
      `.lean` path — the one blocking pre-commit gate.
- [x] `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no finding naming
      a path this plan created. *(Criterion met and read exactly as written: the script exits 1 on
      11 new stale `Last verified:` dates, and not one names a path under `BimodalLib/ProofMode/`
      or any other path this plan created. The 11 are directories concurrent sibling tasks
      committed into today.)*
- [x] All 19 entries have a recorded run-A disposition and a recorded run-B disposition.
      *(Enforced mechanically rather than asserted: the sweep refuses an entry missing either its
      `reprove` or its `compare` record, and reports run B as the whole 19-entry selection with
      the 2 variants substituted — 146 against 82 — rather than as the 2 variant records alone.)*

## Artifacts & Outputs

- `docs/development/proof-mode-adequacy-perpetuity.md` — the gate report and its verdict
- `BimodalLib/ProofMode/` — three fragment directories, their entry modules, their READMEs, and
  `Complete.lean` with the no-citation check
- `scripts/proof-mode-adequacy-sweep.sh` plus
  `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean` — the one-command re-runnable sweep
- `data/proof-mode-adequacy-sweep.jsonl` and its `_metadata.json` sidecar — the gate's dataset
- Repairs: `BimodalLib/Pairing.lean`, `BimodalLib/Diagnostics/{Emit,Record}.lean`
- Re-pinned `docs/development/proof-mode-cost-baseline.md`
- Regenerated `BimodalLib/INDEX.md`
- `specs/947_proof_mode_reprove_perpetuity/summaries/01_*-summary.md` at completion

## Rollback/Contingency

The four repair phases (1–4) are independently valuable and independently revertible: each
touches a disjoint file set, and each has a single-command verification that says whether it
landed. Reverting any one of them restores the measured starting state exactly.

If Phase 2's repair cannot be made to work — if the `noncomputable` route turns out to be blocked
by something beyond the two `addAndCompile` sites — the gate cannot be run as the description
specifies, and the correct outcome is `[BLOCKED]` with the measurement, not a sweep that silently
drops every leaf-automation entry. The entries that close by `lclose` alone are 41 of the 85-entry
pool and 1 of the 19 selected, so a sweep run without them would not be a sweep of this selection.

If the verdict comes out RE-PLAN, that is a successful completion of this task, not a failure:
the task owns the verdict, not a particular value of it. `requires_user_review: true` is set so
that none of the five records a GO would open is dispatched on the unrevised plan.

Per `.claude/rules/plan-compliance.md`, a step in this plan that genuinely cannot be executed as
written is escalated as `[BLOCKED]` with what was tried, never silently replaced with a different
step.
