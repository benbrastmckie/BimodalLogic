# Research Report: Task #951

**Task**: 951 - Proof mode: dense and real-time rules
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: Halted at the dependency gate; ~1/10 of the scoped research effort spent
**Dependencies**: 947 (`proof_mode_reprove_perpetuity`, status `completed`, verdict **RE-PLAN**), 950 (`proof_mode_split_shared_test_and_guide_files`, status `completed`)
**Sources/Inputs**: - `docs/development/proof-mode-adequacy-perpetuity.md`; `specs/state.json`; `FormalSystem/Theorems/LinearityDerived.lean`; `FormalSystem/Theorems/DedekindDerived.lean`; `FormalSystem/ProofSystem/Axioms.lean`; `FormalSystem/Automation/ProofMode/TemporalZTime.lean`; directory listings of `FormalSystem/{Theorems,Automation}/ProofMode/`, `Tests/BimodalTest/Automation/ProofMode/`, `docs/user-guide/proof-mode/`
**Artifacts**: - `specs/951_proof_mode_dense_and_real_time_rules/reports/01_dense-real-time-rules.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **This dispatch stopped at its own declared dependency gate and did not perform the scoped
  research.** The task record filed its dependency on `proof_mode_reprove_perpetuity` as
  satisfied "with a GO verdict only (FIRST read
  docs/development/proof-mode-adequacy-perpetuity.md; on RE-PLAN stop and report)". That
  document's verdict line reads **`## Verdict: RE-PLAN`**. The stop condition fired.
- The gate failed two of three GO clauses: scripts were **148 tactic invocations against 82**
  hand (1.80x loss) and won **4 of 19** entries (2 ties, 13 losses). The third clause — no
  term-mode escape longer than its original — was satisfied, and every one of the 19 entries
  closed. RE-PLAN is a verdict on *brevity*, not on reach.
- The adequacy document names **this record by name** among five it holds, with a specific
  revision: "Neither should be dispatched expecting a length improvement... Revise the claimed
  benefit to coverage of statements run A cannot reach at all, which is a real and measured gap
  (items 5 and 6 of the missing-rule list)."
- The four Lean anchors the task description names all exist with the frame hypotheses the
  description claims, so the record's *technical* premise is intact; only its *claimed benefit*
  is falsified. Grounding detail is recorded below so a re-plan does not have to re-derive it.
- Recommended disposition: **`/revise 951`** to restate the task's DONE WHEN benefit as coverage
  rather than brevity, then re-dispatch research. A user decision is requested rather than
  assumed, because the choice of replacement criterion is the user's to make.

## Context & Scope

The task asks for pure rules plus tactics exposing DN at `Dense` and PU, SEP and CO at `RTime`,
each with a frame certificate solved when reflexive and otherwise surfaced as an ordinary Lean
goal, in both TM and TM-plus, with tests at a concrete and at an abstract frame class.

The dispatch carried one hard precondition ahead of all of that, quoted above. Honouring it is
the whole of this report. No Mathlib search, no rule design, no tactic survey and no build was
performed, because a research product built on the falsified premise is the specific waste the
precondition exists to prevent.

**Evidence tier, stated rather than implied.** Every finding below is from reading committed
source and committed documentation. The `lean-lsp` index was not consulted and
`scripts/proof-mode-adequacy-sweep.sh` was not run, so no figure here is independently
re-measured — the gate figures are quoted from the page that owns them. Declaration existence
and signature shape were established by grep against source, which is proof of presence but not
of elaboration.

## Findings

### Codebase Patterns

**The gate verdict, as filed.** `docs/development/proof-mode-adequacy-perpetuity.md` opens
`## Verdict: RE-PLAN` and tabulates:

| GO clause | Required | Measured | Verdict |
|---|---|---|---|
| Shorter in aggregate | script < hand | 148 against 82 (1.80x loss) | fails |
| Shorter for a clear majority | more than half of 19 | 4 wins (2 ties, 13 losses) | fails |
| No escape longer than its original | escape <= original | no entry needs an escape | satisfied |

The page states the cause is structural rather than a shortfall in any one script: the hand
proofs are short because the library has already factored its own work, so the comparison is a
factored library against an unfactored script. It also records that the excluded richer rule set
(run B) bought **two invocations across all nineteen entries** and moved not one win, tie or
loss — which is the measurement that bears directly on this record.

**Dependency state.** `specs/state.json` records #947 `proof_mode_reprove_perpetuity` as
`completed` and #951's `dependencies` as `[947, 950]`. The dependency is *closed*; it is closed
with the wrong verdict. Nothing in the document amends or reverses the verdict, and no later
sweep result was found.

**The task's Lean anchors are all real.** Each was located in committed source with the frame
hypothesis the description claims:

| Named in description | Location | Shape |
|---|---|---|
| `LinearityDerived.density` (DN) | `FormalSystem/Theorems/LinearityDerived.lean:140` | `def density {fc : FrameClass} (h : FrameClass.Dense ≤ fc) (φ : Formula)` |
| `DedekindDerived.coDerived` (CO) | `FormalSystem/Theorems/DedekindDerived.lean:44` | `coDerived {fc} (h_fc : FrameClass.RTime ≤ fc) (φ) : ⊢[fc] Formula.co φ` |
| `prior_U_gap` (PU) | `FormalSystem/ProofSystem/Axioms.lean:410` | axiom constructor; `minFrameClass = .RTime` (`:628`) |
| `sep` (SEP) | `FormalSystem/ProofSystem/Axioms.lean:421` | axiom constructor; `minFrameClass = .RTime` (`:629`) |

So the description's `Dense ≤ fc` / `RTime ≤ fc` certificate claim and its "`prior_U_gap` and
`sep` are axiom constructors at RTime" claim both hold against live code.

**The certificate policy the record says to reuse already exists and is documented.**
`FormalSystem/Automation/ProofMode/TemporalZTime.lean`'s module docstring states it in one line:
"The integer-time gate reuses an exact local certificate or decides a concrete tag. An abstract
gate remains an explicit proof obligation." That is precisely the policy the description assigns
to the new `Dense`/`RTime` gates, and `lstep` (`:241`) and `linvariant` (`:246`) are its two
existing consumers. A re-planned record can take this file as its pattern source rather than
designing the policy afresh.

**The description's "frame-specific rules cover ZTime only" claim holds.** Among
`FormalSystem/Theorems/ProofMode/` and `FormalSystem/Automation/ProofMode/`, `TemporalZTime.lean`
(plus `PlusTemporalZTime.lean` on the rules side) is the only frame-class-suffixed family. The
split record's layout is likewise in place: `Tests/BimodalTest/Automation/ProofMode/` holds
per-family test files including `TemporalZTimeTest.lean`, and `docs/user-guide/proof-mode/` holds
per-family pages including `temporal-ztime.md`.

**One naming divergence to settle at plan time, not now.** The description says "Expected new
modules: Dense.lean, Real.lean and their Plus copies"; the architecture record says modules
"TemporalDense, TemporalRTime"; and #951's own `file_scope` in `specs/state.json` names
`TemporalDense.lean` / `TemporalRTime.lean`, `TemporalDenseTest.lean` /
`TemporalRTimeTest.lean`, and `temporal-dense.md` / `temporal-rtime.md`. The `file_scope` and the
architecture record agree with each other and with the existing `TemporalZTime` precedent; the
description's "Dense.lean, Real.lean" is the outlier. Follow `file_scope`.

### External Resources

No external search was performed. The relevant resources are internal: the adequacy document,
the missing-rule list it carries, and the ZTime family as the pattern precedent.

### Recommendations

- **Stop this research phase and route #951 through `/revise` before re-dispatching research.**
  The dependency gate's stop condition fired on a verdict the task record itself declared
  disqualifying, so continuing would produce a research product the gate says must not be built
  on. [No compiled gate applicable]
- **Replace the record's claimed benefit with a coverage criterion, per the adequacy document's
  own instruction for this record.** It should not be dispatched expecting a length improvement:
  the richer rule set already in the tree bought two invocations across nineteen entries. The
  document directs the benefit be restated as "coverage of statements run A cannot reach at all,
  which is a real and measured gap (items 5 and 6 of the missing-rule list)". [No compiled gate
  applicable]
- **Keep the record's technical content unchanged.** All four rule anchors, both frame
  hypotheses, the axiom-constructor status of PU and SEP, the certificate policy and the file
  layout verify against live code. The revision owed is to the DONE WHEN benefit clause, not to
  the rules, the tactics, the frame gates or the test matrix. [No compiled gate applicable]
- **Take `FormalSystem/Automation/ProofMode/TemporalZTime.lean` as the single pattern source for
  the frame gate** when research resumes, rather than designing the local-certificate policy
  independently — it is the documented home of the exact "reuse an exact local certificate or
  decide a concrete tag; an abstract gate stays an explicit obligation" rule the description
  asks for. [No compiled gate applicable]
- **Resolve the module-naming divergence in favour of `file_scope`** (`TemporalDense.lean`,
  `TemporalRTime.lean` and their Plus copies), which matches both the architecture record and the
  existing `TemporalZTime` precedent against the description's outlying "Dense.lean, Real.lean".
  [No compiled gate applicable]

## Decisions

- **Honoured the stop condition literally.** The dependency was filed as satisfied by a GO
  verdict *only*, with an explicit instruction to read the document first and to stop on
  RE-PLAN. The document's verdict is RE-PLAN, so the dispatch stopped. It was not treated as
  advisory, and the closed status of #947 was not read as satisfying the condition — the
  condition is on the verdict, not on the status.
- **Performed a bounded grounding pass anyway, and no more.** Verifying that the four named
  anchors exist with their claimed frame hypotheses is cheap, is independent of the falsified
  brevity premise, and spares a re-planned dispatch from re-deriving it. Rule design, Mathlib
  search, tactic survey and any build were all left undone deliberately.
- **Did not revise the task description.** Rewriting a DONE WHEN clause is `/revise`'s job and
  turns on a criterion choice that is the user's, not research's.
- **Set `user_decision` on the return** rather than selecting a replacement criterion unilaterally.

## Risks & Mitigations

- **Risk**: the stop reads as a research failure rather than as the gate working. **Mitigation**:
  the verdict, its three clauses and the document's own instruction for this record are quoted
  above, so the reason is checkable in one place.
- **Risk**: a re-plan weakens the record into something unmeasurable by dropping brevity without
  putting anything in its place. **Mitigation**: the adequacy document names concrete substitutes
  — coverage, axiom profile, and the derivation actually built — and names the two specific
  measured gaps (items 5 and 6) this family's rules could close.
- **Risk**: the gate figures are stale. The document pins a measured surface commit
  (`e7a93a7f...`) and `scripts/proof-mode-adequacy-sweep.sh` re-probes staleness as its first
  action, exiting 3 if the surface moved. **Mitigation / honest limit**: this dispatch did not run
  that command, so it confirms the verdict *as filed* and not that the pin is still current. A
  re-plan that wants to rest on the figures should run the sweep.
- **Risk**: concurrent sibling #948 is researching `BimodalLib/ProofMode/TemporalBoolean/` and
  `BimodalLib.lean` this same cycle. **Mitigation**: no file outside this task's own `specs/`
  directory was written, so there is no territory overlap to reconcile.

## Tactic Survey Results

- Not applicable (no tactic survey performed). The dispatch halted at its dependency gate before
  any proof goal was opened, so there was no goal to survey tactics against.

## Context Extension Recommendations

- **Topic**: a verdict-gated dependency, where a dependency's *closed status* and its *verdict*
  can disagree and only the verdict governs admission.
- **Gap**: the orchestrate dependency model tracks dependency status, and a record can declare a
  verdict precondition only in English inside its own description. Nothing mechanical reads it,
  so the precondition is enforced entirely by the dispatched agent happening to read and obey
  prose — and five records here share this one precondition.
- **Recommendation**: a verdict-precondition field that preflight can check, so a record gated on
  a GO is refused at admission rather than spending a dispatch to self-refuse. This belongs in
  the agent-system source store (the core or lean extension's own admission guidance), filed as
  its own task in the repository whose filesystem holds that `source_dir` — not hand-authored
  under `.claude/**` here.

## Appendix

### What was read

- `docs/development/proof-mode-adequacy-perpetuity.md` — verdict table, the admitted
  `ltemporalIntroKeeping` declaration, provenance pin, reproduction command, the eight-item
  missing-rule list, run B's finding, and `## What each downstream record should change`
- `specs/state.json` — status and dependency edges for #947, #950, #951, #952; #951's `file_scope`
- `FormalSystem/Theorems/LinearityDerived.lean`, `FormalSystem/Theorems/DedekindDerived.lean`,
  `FormalSystem/ProofSystem/Axioms.lean` — the four rule anchors and their frame hypotheses
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` — the frame-gate certificate policy and
  the `lstep` / `linvariant` syntax declarations
- Directory listings establishing the ZTime-only frame coverage and the per-family test and guide
  layout

### The two measured gaps the revision should point at

Quoted from the adequacy document's missing-rule list, because they are what a coverage-based
benefit for this family would be measured against:

- **Item 5, `lsometimesCases`**: its three branches open and the present one closes, but the past
  and future branches hand back `Formula.somePast φ`, which is `⊤ S φ` — a since formula, not an
  implication — so `lapply` is refused. "This is not a selection with no entry of the right
  shape: it is a run-A rule two of whose three branches run A cannot read."
- **Item 6, `lsometimesIntro`**: `bridge1`'s conclusion comes from *refuting* `□△φ`, so no time
  holds a witness for `▽¬φ`, and a `▽` introduction is exactly a witness rule. The proposed
  description is a `▽` introduction from a refutation rather than from a witness.

### Searches not performed

No `lean_leansearch`, `lean_loogle`, `lean_leanfinder`, `lean_state_search` or
`lean_hammer_premise` query was issued, and no rate limit was reached. The dispatch halted before
rule discovery began.
