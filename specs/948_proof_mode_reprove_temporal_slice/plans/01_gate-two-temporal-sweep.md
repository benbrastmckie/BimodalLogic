# Implementation Plan: Task #948

- **Task**: 948 - proof_mode_reprove_temporal_slice
- **Status**: [IMPLEMENTING]
- **Effort**: 17 hours
- **Dependencies**: 947 (`proof_mode_reprove_perpetuity`), 949 (`proof_mode_linearity_case_tactic`), 950 (`proof_mode_until_since_intro_unfold_induction`), 972 (`theorem_library_tableau_pipeline`) — all recorded completed
- **Research Inputs**:
  - specs/948_proof_mode_reprove_temporal_slice/reports/01_gate-two-temporal-sweep-selection.md
  - The Phase 5 blocker-research dispatch (`.dispatch/13-aux-blocker-research.md`), which returned
    findings as text rather than a report file; its measured results are integrated under
    `### Research Integration` below.
  - `specs/948_proof_mode_reprove_temporal_slice/.decisions.json` — the recorded user decision on
    the Phase 5 blocker, and the obligation it attaches.
- **Reports Integrated**: 01_gate-two-temporal-sweep-selection.md
- **Artifacts**: plans/01_gate-two-temporal-sweep.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/plan-compliance.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `15c25b6260d7d2ad4866b5851bc0435234b93319`

## Overview

Gate two measures the linear-time proof-mode rule set against the results library: a selection of
38 registered theorem entries is fixed here, before any script is written, with a stated reason per
entry; **34 of those 38 are landable and four are excluded on measured evidence** — every one of
the seven in-scope `ConnectDerived` rows is refused by the mode, so the description's
`ConnectDerived` floor of four is broken rather than met, and the refusals with their quoted
tactic messages are the gate's result for that fragment (see `## Decisions` and Phase 5's
`#### Reasoned Exclusions`). One proof-mode script is written per landable entry under
`BimodalLib/ProofMode/<Fragment>/`,
elaborated against the type of its registered statement and citing nothing it is measured against;
and one report records per-entry measurements plus every rule the set still lacks. The selection is
reported in two tiers — independent entries, which carry the length comparison, and rule-home
entries, which are ancestors of the rules their scripts invoke and so measure packaging rather than
adequacy — with the partition computed by a build invariant instead of maintained by hand. The one
command that reproduces gate two also re-runs gate one, against a committed per-fragment coverage
baseline, so a fall in coverage on an already-swept fragment is a reported regression rather than a
silent one.

### Research Integration

The research report settled four things a plan could not safely guess, and each one shapes a phase
below:

- **43% of the candidate pool is circular.** 66 of the 154 in-scope registered entries are
  ancestors of some proof-mode rule: the rule a script invokes descends from the registered
  statement the script is a second proof of. `assert_no_reference_citation` passes them anyway,
  because it reads direct constants only. Every natural home for an M4 rule is in this class. Hence
  the two-tier selection (Phases 3–8) and the computed descent invariant (Phase 2).
- **The length comparison is near-empty on this pool.** 98 of 154 in-scope entries (64%) have a
  reference proof with no tactic block, so `hand_proof_length` is 0 and the entry is an automatic
  loss whatever the script does. Hence length is reported on tier I only, with the
  zero-denominator share as a headline figure (Phase 10).
- **The sweep will not run today.** `scripts/proof-mode-adequacy-sweep.sh` exits 3 (`STALE SWEEP`)
  because the gate-one report pins a measured-surface commit the surface has since moved past.
  Re-running with the current head reproduced gate one exactly, so the repair is a re-pin and not a
  re-measurement. Hence Phase 1.
- **Fifteen scripts were already written and elaborated.** Twelve closed by the mode's rules on the
  first attempt, one needed `noncomputable reprove`, and two did not close — one of which
  (`lprogress trans`) was refused by the tactic itself. The script phases below inherit real
  feasibility evidence rather than a reading of rule names against statement shapes.

The Phase 5 blocker-research dispatch added two further settled facts, and both reach past Phase 5:

- **A non-closing entry cannot be recorded at all, so `not_closed` is structurally unreachable
  from an entry module.** `BimodalLib/Pairing.lean:76` elaborates a script against the registered
  statement's type, and `BimodalLib/Diagnostics/Emit.lean:561-563` requires an *enclosed
  elaborating `command`* before it emits anything; the zero-sorry gate C3 forecloses the only
  other route. Corroborated independently by gate one's own committed baseline, which records
  `not_closed: 0` on all three of its modules. Consequence: every `record outcome "not_closed"`
  fallback this plan prescribed — Phase 5's, Phase 6's entry 26, and the Rollback/Contingency
  bullet — is **not executable** and is replaced below by a reasoned exclusion plus a recorded
  refusal. This is a finding about the gate's own apparatus, independent of the rule set, and
  Phase 10 reports it as such.
- **`FormalSystem.Theorems.ContextualProofs` is genuinely absent from `bannedNamespaces`.**
  Verified at `BimodalLib/ProofMode/Complete.lean:98-105`, whose docstring records only
  `Propositional` and `DerivedAxioms` as deliberate omissions. That module holds `connectFutureCtx`
  and `untilFCtx`, which would close two of the excluded entries as raw term escapes. No script
  takes that route; see `## Decisions` for why the ban is not widened here and what mechanical
  guard replaces widening it.

The dispatch also re-measured three things this plan's later phases depend on, and all three held:
16 of the planned 38 entries have landed (`Base.lean` 13, `Connect.lean` 3); the committed coverage
baseline still holds gate one's 3 modules and 19 entries only, so gate two's baseline rows are owed
by Phase 9 exactly as planned; and no owed edit falls outside this task's existing `file_scope` or
touches the concurrent sibling's `FormalSystem/{Theorems,Automation}/ProofMode/` territory.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

This dispatch carried no `roadmap_path`, so no roadmap consultation was performed. `specs/ROADMAP.md`
exists in the tree but was not read; the milestone this work sits under is recorded in
`records/proof-mode.md` as M5, gate two, in the Evaluation lane, and that record was read.

## Premise Re-Validation

Every trigger-class claim the dispatch extracted from the task description was checked against live
state at plan time, with the result stated whether or not it changed anything. Measurements are at
starting commit `15c25b6260d7d2ad4866b5851bc0435234b93319`.

| Claim in the description | Result at plan time | Consequence |
|---|---|---|
| Scope is entries registered from `TemporalBoolean` (Base, ZTime) and the rest of `ModalTemporalBoolean` (Base) | **CONFIRMED, independently re-derived.** An inventory resolving every `register_theorem` row in the three registries to its declaring module found **154** rows: 109 at `TemporalBoolean/Base`, 16 at `TemporalBoolean/ZTime`, 29 at `ModalTemporalBoolean/Base`. 56 have a tactic reference proof, 98 are terms. | Selection drawn from this pool |
| At least four entries registered from each of `TemporalDerived.lean`, `ConnectDerived.lean`, `LinearityDerived.lean` | **CONFIRMED, and one floor is unmeetable in scope.** Re-derived per declaring module: `TemporalDerived` 67 in scope (14 with a tactic body), `ConnectDerived` **7** (1), `LinearityDerived` **3** (1). The three `LinearityDerived` rows in scope are `tempLinearity`, `tempLinearityLegacy`, `tempLinearityPast`. | The floor is met by crossing the fragment clause — see Decisions |
| `tempLinearity` is included | **CONFIRMED available**, registered at `TemporalBoolean/Base`, declared at `FormalSystem/Theorems/LinearityDerived.lean` | Entry 3 |
| At least one proof using US (`enrichment_until`) or UF (`self_accum_until`) | **CONFIRMED, and sharpened.** Both names are **axiom constructors** (`Axiom.enrichment_until`, `Axiom.self_accum_until`), not registered theorems — so the clause means an entry whose derivation uses them. Direct users among the 154: `ConnectDerived.connectFuture` (US), `ConnectDerived.discreteSymmFwd` (US), `DedekindDerived.someFutureAllPastUntlTop` (UF), `LinearityDerived.tempLinearity` (UF), `DiscreteUnfolding.dfSchema` (US), `DiscreteUnfolding.unfoldForward` (UF), `DiscreteUnfolding.z1Schema` (US). | The mandated `tempLinearity` discharges UF by itself; four more US/UF users are in the selection |
| Location is `BimodalLib/ProofMode/<Fragment>/`, nothing under `FormalSystem/Examples/` | **CONFIRMED as the live convention.** `BimodalLib/ProofMode/` holds `Boolean/`, `ModalBoolean/`, `ModalTemporalBoolean/` and `Complete.lean`; `records/proof-mode.md`'s Lanes table puts Evaluation work there. | No path under `FormalSystem/Examples/` appears in any phase |
| Entries admitted by the tableau pipeline are included where they exercise something hand proofs do not | **CONFIRMED by exclusion.** The six `BimodalLib/Theorems/Enumerated/Base.lean` rows were generated at `--fragment Boolean`; none of their statements carries a temporal operator, so none is in scope. | Reported as a measured absence, not worked around |
| The first gate's sweep is re-run with gate two's, and a fall in coverage is a regression | **CONFIRMED, and the sweep is stale.** The gate-one report pins `e7a93a7f60142b2b48197d24c9d466a93fc917f2`; the measured surface's head is `f6076a09638150c409abe739a1c95dbc35e3013c`. The verbatim run exits 3 with "Nothing was measured". | Phase 1 re-pins; Phase 9 adds the baseline comparison |
| Records, outcomes and failure classes are as in gate one | **CONFIRMED and constraining.** The sweep asserts the emitted record key set against `docs/reference/diagnostics.md` in **both** directions and exits 2 on divergence. | No record-schema change anywhere in this plan |

### Recorded gate baselines

Measured at the starting commit above, and held fixed as the comparison points Phase 10 reads.

| Gate | Invocation | Measured result at `15c25b626` |
|---|---|---|
| Count freshness (commit-blocking) | `bash scripts/typst-sync-check.sh --counts-only` | **exit 0**, `MISMATCH_COUNT=0` — GREEN |
| Module invariants | `bash scripts/check-module-invariants.sh --no-build` | **exit 1**, exactly one failing group: **C5, 4 findings** — `BimodalLib/INDEX.md:299` and `:310` (`BimodalLib.ProofMode.ModalTemporalBoolean.RunB`), `BimodalLib/INDEX.md:305` (`BimodalLib.ProofMode.NegativeControl`), `docs/development/proof-mode-adequacy-perpetuity.md:284` (`BimodalLib.TheoremEntry`). Every other check PASS or INFO. |
| Adequacy sweep | `bash scripts/proof-mode-adequacy-sweep.sh` | **exit 3**, `STALE SWEEP`, nothing measured |
| Measured-surface head | `git log -1 --format=%H -- <the seven SURFACE members>` | `f6076a09638150c409abe739a1c95dbc35e3013c` |
| Library index | `BimodalLib/INDEX.md` `## Second proofs` | **22** second proofs |
| Library index freshness | `bash scripts/library-index.sh --check` | **NOT MEASURED at plan time** (needs a `BimodalLib` build). Phase 1 measures it and records the figure. |

C5 is the one gate that is red at the starting commit, and it is red for the reason
`context/project/lean4/patterns/plan-authoring-gate-collisions.md` Condition 9 names: its
module-path regex cannot tell a declaration or namespace name from a module path. Three of its four
findings are in the **generated** `BimodalLib/INDEX.md`, which this plan regenerates. Phase 10's
criterion is therefore per-check and baseline-relative, never "the script exits 0".

## Goals & Non-Goals

**Goals**:

- Fix the gate-two selection in this plan, before any script exists, with a stated reason per
  entry and a stated tier per entry, meeting every floor the record imposes that is meetable — and,
  where a floor is not meetable from the in-scope pool, reporting the break with each candidate's
  own refusal rather than substituting an easier entry or passing the break off as met.
- Write one proof-mode script per selected entry under `BimodalLib/ProofMode/<Fragment>/`, paired
  by `reprove` with its registered statement, citing neither that statement nor any declaration
  that restates it, and carrying the same diagnostic records gate one emits.
- Compute the independent/rule-home partition as a build invariant over each script's transitive
  constant closure, with a negative control, so an ancestor entry cannot be counted as an adequacy
  result by accident.
- Make one command reproduce both gates, per fragment and per tier, against a committed coverage
  baseline that turns a fall in coverage into a reported regression.
- Write the gate-two report with per-entry measurements, the two tier aggregates reported
  separately, the zero-denominator share as a headline, and a missing-rule list in which every item
  is either resolved here or carries a proposed follow-up description.

**Non-Goals**:

- No change to the diagnostic record schema. The sweep's bidirectional field-set assertion against
  `docs/reference/diagnostics.md` exits 2 on divergence, and the description pins records to gate
  one's shape; the descent partition is therefore reported by a build invariant, not by a new field.
- **No declaration-free record emitter, and no change to the record apparatus at all.** The
  recorded decision on the Phase 5 blocker forecloses this route explicitly. `not_closed` stays
  structurally unreachable from an entry module for the whole of this task, and that fact is
  reported as a finding rather than engineered around.
- **No preservation rule added here.** The carrying row that would admit a plain fact into a G/H
  scope is the US/NP connection principle itself, it lands in the concurrent sibling's declared
  territory, and the recorded decision forecloses it. It is named in Phase 10's missing-rule list
  with a proposed follow-up instead.
- No new proof-mode tactic or rule. Where a rule has no registered home, or refuses the shape the
  library offers, that is recorded in the missing-rule list with a proposed follow-up — not fixed
  here. The territory note in the research report applies: the dense/real-time rules record is in
  research on this same tree and owns `FormalSystem/{Theorems,Automation}/ProofMode/`.
- No regeneration of the theorem-library tableau pipeline at a temporal fragment. The absence of
  temporal admitted entries is reported as measured, and a pipeline run is named as a follow-up.
- Nothing added under `FormalSystem/Examples/`. The revised location clause supersedes the original
  description's module path.
- No re-measurement of gate one's figures as new figures. Gate one is re-pinned and reproduced; a
  divergence would be a regression finding, not a new baseline.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A tier-II entry is read as an adequacy result, so the report measures packaging and calls it reach | H | M | Phase 2's computed descent invariant plus two separately reported aggregates; tier II never contributes to brevity |
| The widened banned-namespace list rejects one of gate one's 19 existing scripts | H | M | Phase 2 re-elaborates every existing entry module against the widened list before the phase closes; `Propositional` is deliberately excluded, because `lleft`/`lright` emit `orIntroL`/`orIntroR` |
| Each script phase moves the measured-surface head, so the sweep is stale for the whole middle of the plan | M | H | Script phases verify by a scoped build plus a direct `lake env lean` of the new module; only Phases 1, 9 and 10 run the sweep, and they pass `--pin` explicitly |
| `luntil induction` leaves an M4 done-when clause unmeasured | M | M | Entry 26 is budgeted with a real attempt. A `not_closed` record is **not** the fallback — it is unrecordable (see Research Integration); on failure the entry is excluded by Phase 6's own `#### Reasoned Exclusions` with its surviving obligation and the refusing tactic's message quoted in the module docstring, which gate two's no-verdict form accepts |
| A later phase reads the superseded `not_closed` fallback and waits on a record that cannot exist | H | M | Every site that prescribed it is rewritten in this revision — Phase 5's blocker entry, Phase 6's entry-26 task and verification, Phase 9's reporting task, the Testing & Validation list, and the Rollback/Contingency bullet. The replacement route is uniform: exclude the entry, quote the refusal, and report the apparatus finding |
| A remaining entry escapes through `FormalSystem.Theorems.ContextualProofs`, which the citation ban does not cover | H | L | The ban is not widened (re-elaborating every gate-one script against a widened list is Phase 2 work, and Phase 2 is closed); instead Phases 6, 7 and 8 each verify `grep -n 'ContextualProofs' <new module>` returns nothing, and Phase 10 carries the widening as a proposed follow-up |
| `lprogress` stays unexercised after one refused attempt | M | H | The refusal is itself the measurement; entry 11 records it with its message, and the family is named in the missing-rule list with a proposed follow-up |
| Regenerating `BimodalLib/INDEX.md` adds C5 findings | M | M | Phase 10 pre-authorizes `scripts/module-invariants-allowlist.txt` entries for `BimodalLib.ProofMode.*` namespace names, per Condition 9; the criterion is baseline-relative |
| A sibling task's in-flight edit under `FormalSystem/Automation/ProofMode/` breaks a build mid-phase | M | M | The dispatch declares one concurrent sibling in research on the dense/real-time rules; an unexpected failure outside this plan's own file scope is reported, not assumed to be this task's regression |
| A phase commit is refused by the count-freshness hook | L | L | Measured green at the starting commit, and `typst-status-counts.sh` counts only `FormalSystem/`, `Tests/` and `BimodalTools/` — none of which any phase touches. Contingency named per phase: run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`. |

## Decisions

- **The selection is reported in two tiers, and the partition is computed rather than asserted.**
  Tier I entries are not ancestors of any rule their script invokes; they carry the length
  comparison and the adequacy claim. Tier II entries are ancestors, included because they are the
  only registered homes for several linear-time rules and the record requires the selection to
  exercise every rule the set provides; their records count toward coverage, failure classes and
  tactic usage, and never toward brevity. Both aggregates are published, because suppressing tier
  II's figures would hide the circularity rather than measure it.
- **The `LinearityDerived` floor is met by crossing the fragment clause, not the frame-class
  clause.** Only three `LinearityDerived` rows are registered in scope, against a floor of four.
  `orInlThm` and `orInrThm`, declared in the same module and registered at `Boolean/Base`, bring it
  to five. This also discharges a recorded gate-one gap: `lleft`/`lright` had no registered home,
  and these two statements are exactly the constructively provable disjunction goals that pair
  needs. The alternative, `density` at `Dense`, crosses the frame-class clause instead, and
  dense-time rules belong to a record still in research. The report states the crossing rather than
  passing it off as in-fragment.
- **The two `Boolean/Base` rows go in a new module, not into gate one's existing one.** The sweep
  aggregates run A over every record emitted by its `MEASURED` array, so adding entries to
  `BimodalLib/ProofMode/Boolean/Base.lean` would move gate one's recorded 19-entry,
  148-against-82 aggregate. They land in `BimodalLib/ProofMode/Boolean/Linearity.lean`, and the
  sweep aggregates per gate.
- **One pin, read from both reports, rather than a second independent pin.** The sweep parses its
  measured-surface pin from a provenance line in the gate-one report. Phase 1 turns that into a
  list of provenance documents, parses a pin from each present document, and refuses when two
  disagree. One command then measures both gates at one surface commit, and two reports cannot
  drift into quoting figures taken against different code.
- **The coverage baseline is a committed file, because the dataset is not.** `/data` is gitignored,
  so `data/proof-mode-adequacy-sweep.jsonl` is regenerated and never committed, and a regression
  check has nothing durable to diff. `scripts/proof-mode-adequacy-baseline.json` carries per-module
  entry counts, outcome counts and the tier column, beside the script that reads it and in the
  convention `scripts/header-attribution-baseline.txt` and `scripts/module-invariants-allowlist.txt`
  already use.
- **No run-B variant set for gate two.** Gate one's run B existed to report the excluded rule set
  beside the admitted one; that merge has landed, so there is one rule set to measure and a second
  namespaced run would measure nothing. A practical consequence: no `RunB` namespace is introduced,
  so no new capitalized namespace component enters `BimodalLib/INDEX.md`, which is the shape C5
  flags.
- **The `ConnectDerived` floor is broken, on a recorded decision, and the break is the gate's
  result for that fragment.** All seven in-scope `ConnectDerived` rows are refused by the mode:
  three on the missing plain-fact preservation row in
  `FormalSystem/Automation/ProofMode/Carrying.lean`, the rest because nothing eliminates an Until
  at an arbitrary frame class. The description mandates four entries from that module; no landable
  entry meets it. The recorded decision (`.decisions.json`) accepts the break rather than adding
  the preservation rule or changing the record apparatus, and attaches an obligation: the gate's
  result must carry **each of the seven rows' own refusal with the refusing tactic's quoted
  message**, plus the mechanism that makes a `not_closed` outcome unrecordable, so a later reader
  can check the floor was broken on measured evidence rather than abandoned. Phase 5's
  `#### Reasoned Exclusions` records the four selected rows; Phase 10's report discharges the
  seven-row obligation and the apparatus finding. Nothing in this plan treats the floor as met.
- **The citation ban is not widened to `FormalSystem.Theorems.ContextualProofs`; a grep guard
  replaces widening it.** That module is genuinely absent from `bannedNamespaces`
  (`BimodalLib/ProofMode/Complete.lean:98-105`) and holds `connectFutureCtx` and `untilFCtx`,
  which would close two excluded entries as term escapes. No script takes that route, so no
  evasion has occurred. Widening the list is a Phase 2 edit that would re-elaborate all 19
  gate-one scripts against the new list — the risk the Phase 2 risk row was written for — and
  Phase 2 is closed. The cheap honest substitute is mechanical and carries no re-elaboration
  risk: Phases 6, 7 and 8 each verify that no new module names the module at all, and Phase 10
  names widening the ban as a proposed follow-up with its own durable anchors.
- **This plan declares zero Lean goals.** Every theorem-shaped deliverable here is created by
  `reprove X as Y := t`, which elaborates the script against the **type of the registered
  statement** — a mechanical pin stronger than a hand-written signature, and one this plan cannot
  restate without risking pinning a different statement. A `## Lean Challenge Statements` block
  would also be read by `lean-plan-compliance-check.sh`'s declaration-keyword matcher, which
  reports any identifier not declared by `theorem`/`lemma`/`def`/`instance` as missing — and
  `reprove` is a command, so every script name would false-positive. The section therefore carries
  the zero-goal marker, and `- **Goals**:` names no identifiers.

## The Selection

38 entries, fixed here before any script was written; **34 are landable and 4 are excluded on
measured evidence** (entries 14-17, all four `ConnectDerived` rows — see Phase 5's
`#### Reasoned Exclusions`). The selection itself is **not** re-cut: the four excluded rows stay in
this table with their original stated reason, because a gate that quietly re-drew its own selection
after measuring it would be unreadable. Every count downstream of this table is therefore stated
twice where it matters — the 38 that were selected, and the 34 that can land.

**Tier** is the hypothesis Phase 2's invariant confirms: `II` means the
entry is an ancestor of a rule its script invokes (packaging), `I` means it is not (adequacy).
Ancestor classifications marked † are carried from the research report's measured closure over 198
`FormalSystem.Theorems.ProofMode` declarations; the rest are this plan's hypotheses, and the
invariant decides all of them.

### Entries for Phase 3 — `BimodalLib/ProofMode/TemporalBoolean/Base.lean`, the linearity block

| # | Registered statement | Rule under test | Tier | Why this entry |
|---|---|---|---|---|
| 1 | `FormalSystem.ProofSystem.DerivedAxioms.linearUntilLegacy` | `llinearity cases`, Until shape | II† | The only registered statement in the Until shape the rule takes |
| 2 | `FormalSystem.ProofSystem.DerivedAxioms.linearSince` | `llinearity cases`, Since shape | II† | The only candidate for the one rule shape research found with no measured home at all |
| 3 | `FormalSystem.Theorems.LinearityDerived.tempLinearity` | `llinearity cases`, future | II† | Mandated by the record; a direct `Axiom.self_accum_until` user, so it discharges the UF clause |
| 4 | `FormalSystem.Theorems.LinearityDerived.tempLinearityLegacy` | `llinearity cases`, future | II† | The disjunct rotation of entry 3; exercises whether the rule's output shape survives a rotation |
| 5 | `FormalSystem.Theorems.LinearityDerived.tempLinearityPast` | `llinearity cases`, past | II† | The Since-side mirror the record requires, and the only `LinearityDerived` row with a tactic reference proof |

### Entries for Phase 4 — `BimodalLib/ProofMode/TemporalBoolean/Base.lean`, the Until/Since rule-home block

| # | Registered statement | Rule under test | Tier | Why this entry |
|---|---|---|---|---|
| 6 | `FormalSystem.Theorems.TemporalDerived.untilIntroRule` | `luntil intro` | II† | The introduction rule's own registered shape |
| 7 | `FormalSystem.Theorems.TemporalDerived.sinceIntroRule` | `lsince intro` | II† | The Since mirror of entry 6; measured closing at 6 invocations in research |
| 8 | `FormalSystem.Theorems.DiscreteUnfolding.untilContractRule` | `luntil contract` | II† | The contraction rule's own registered shape |
| 9 | `FormalSystem.Theorems.DiscreteUnfolding.sinceContractRule` | `lsince contract` | II† | The Since mirror of entry 8 |
| 10 | `FormalSystem.Theorems.TemporalDerived.prevOfAllPastRule` | `lstep past` | II† | The only registered home for the past step rule |
| 11 | `FormalSystem.Theorems.TemporalDerived.leadsToTransRule` | `lprogress trans` | II† | Research measured the tactic refusing this shape; the refusal is the measurement the `lprogress` family owes |
| 12 | `FormalSystem.Theorems.TemporalDerived.sometimesToOr` | `lsometimes cases` | II† | The elimination direction of the `lsometimes` family |
| 13 | `FormalSystem.Theorems.DiscreteUnfolding.unfoldBackward` | `lsince expand` / past unfolding | II† | The backward half of the unfolding pair, at Base; two rules descend from it |

### Entries for Phase 5 — `BimodalLib/ProofMode/TemporalBoolean/Connect.lean`, the independent Base block

| # | Registered statement | Rule under test | Tier | Why this entry |
|---|---|---|---|---|
| 14 | `FormalSystem.Theorems.ConnectDerived.connectPast` | scope chain, past connection | I | The only `ConnectDerived` row with a tactic reference proof, so the only one that can contribute to the length comparison. **EXCLUDED** — refused on the missing plain-fact preservation row |
| 15 | `FormalSystem.Theorems.ConnectDerived.connectFuture` | scope chain, future connection | I | A direct `Axiom.enrichment_until` (US) user; term reference proof, so a deliberate zero-denominator row. **EXCLUDED** — same refusal, future scope |
| 16 | `FormalSystem.Theorems.ConnectDerived.fHImp` | `F H` composition | I | The future-past composition shape; term reference proof. **EXCLUDED** — the goal is not eventual, so no Until elimination applies |
| 17 | `FormalSystem.Theorems.ConnectDerived.untlBotFalseThm` | degenerate Until guard | I | The `U(⊥, ·)` boundary case; term reference proof. **EXCLUDED** — nothing eliminates an Until at an arbitrary frame class |
| 18 | `FormalSystem.Theorems.TemporalDerived.orToSometimes` | `lsometimes`, introduction side | I | Independent with a tactic reference proof; a disjunction goal, which is where `lleft`/`lright` are expected to appear in-fragment |
| 19 | `FormalSystem.Theorems.TemporalDerived.pastCollapse` | past scope collapse | I | Independent, short tactic reference proof; a cheap honest row in the brevity comparison |
| 20 | `FormalSystem.Theorems.DiscreteUnfolding.unfoldTableBackward` | unfolding table, backward | I | Independent, one of the longest tactic reference proofs at Base; a predicted win |

Entries 14–17 were selected to meet the `ConnectDerived` floor of four, and **they do not meet
it**: every one of the seven in-scope `ConnectDerived` rows is refused by the mode, so the floor is
broken, not met. Three of the four are also term reference proofs, which was forced — only
`connectPast` has a tactic body in scope — but that is no longer the binding constraint. The
refusals, with each tactic's quoted message, are the gate's result for this fragment; see
`## Decisions` and Phase 5's `#### Reasoned Exclusions`.

### Entries for Phase 6 — `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean`

| # | Registered statement | Rule under test | Tier | Why this entry |
|---|---|---|---|---|
| 21 | `FormalSystem.Theorems.DiscreteUnfolding.unfoldForward` | `luntil expand` | II† | A direct UF user; 15 proof-mode rules descend from it; measured 7 against 38 in research, the largest win found |
| 22 | `FormalSystem.Theorems.DiscreteUnfolding.z1Schema` | `linduction future` | II† | A direct US user; measured 6 against 29 |
| 23 | `FormalSystem.Theorems.DiscreteUnfolding.untilExpandRule` | `luntil expand` | II† | The expansion rule's own registered shape, beside entry 21's consequence shape |
| 24 | `FormalSystem.Theorems.DiscreteUnfolding.sinceExpandRule` | `lsince expand` | II† | The Since mirror of entry 23 |
| 25 | `FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt` | `lstep future`, leaf automation | II† | The one measured entry that needs `noncomputable reprove`; exercises the leaf closer's noncomputable route |
| 26 | `FormalSystem.Theorems.DiscreteUnfolding.noBlockingTriple` | `luntil induction` | I | The one registered statement where the induction rule applies at all; independent, so its outcome is an adequacy result |
| 27 | `FormalSystem.Theorems.DiscreteUnfolding.dfSchema` | forward unfolding schema | I | Independent, a direct US user, with a tactic reference proof |
| 28 | `FormalSystem.Theorems.DiscreteUnfolding.unfoldTableForward` | unfolding table, forward | I | Independent, one of the longest tactic reference proofs at ZTime; a predicted win |

### Entries for Phase 7 — `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean`

The supporting lemmas filed at `TemporalBoolean` that gate one's report named explicitly as gate
two's inheritance. All five are independent with tactic reference proofs — the single densest
source of honest brevity rows in the whole pool.

| # | Registered statement | Rule under test | Tier | Why this entry |
|---|---|---|---|---|
| 29 | `FormalSystem.Theorems.Perpetuity.alwaysDne` | always-scope double negation elimination | I | Independent, long tactic reference proof |
| 30 | `FormalSystem.Theorems.Perpetuity.alwaysDni` | always-scope double negation introduction | I | The dual of entry 29; tests whether the mode's symmetry matches the library's |
| 31 | `FormalSystem.Theorems.Perpetuity.futureKDist` | K distribution under the future scope | I | Independent, long tactic reference proof; generalized K is a rule the mode claims |
| 32 | `FormalSystem.Theorems.Perpetuity.pastKDistFromFuture` | K distribution, past side | I | The past mirror of entry 31, derived in the library from the future side |
| 33 | `FormalSystem.Theorems.Perpetuity.temporalDualityNeg` | temporal duality under negation | I | Independent; the duality step the scope chain must reproduce without citing it |

### Entries for Phase 8 — `ModalTemporalBoolean/Base.lean` and `Boolean/Linearity.lean`

| # | Registered statement | Target module | Tier | Why this entry |
|---|---|---|---|---|
| 34 | `FormalSystem.Theorems.Perpetuity.persistence` | `ModalTemporalBoolean/Base.lean` | I | The longest independent tactic reference proof in the entire pool; the single best test of where the mode wins |
| 35 | `FormalSystem.Theorems.Perpetuity.boxToPast` | `ModalTemporalBoolean/Base.lean` | I | The past-side modal-temporal bridge gate one left out, beside the `boxToFuture` it did measure |
| 36 | `FormalSystem.Theorems.Perpetuity.bridge2` | `ModalTemporalBoolean/Base.lean` | I | The second bridge row; gate one measured only the first |
| 37 | `FormalSystem.Theorems.LinearityDerived.orInlThm` | `Boolean/Linearity.lean` | I | `lleft`'s only registered home anywhere; the fragment crossing that meets the `LinearityDerived` floor |
| 38 | `FormalSystem.Theorems.LinearityDerived.orInrThm` | `Boolean/Linearity.lean` | I | `lright`'s only registered home anywhere; the mirror of entry 37 |

### Floors: discharged, and one broken

| Requirement | How it is met |
|---|---|
| ≥4 registered from `TemporalDerived.lean` | 7: entries 6, 7, 10, 11, 12, 18, 19 |
| ≥4 registered from `ConnectDerived.lean` | **BROKEN, on a recorded decision, with 0 landable entries.** All seven in-scope rows were tested and every one is refused by the mode: `connectPast`, `connectFuture` and `discretePropagateBwd` on the missing plain-fact preservation row; `fHImp` because the goal is not eventual; `untlBotFalseThm` because nothing eliminates an Until at an arbitrary frame class; `discreteSymmFwd`/`discreteSymmBwd` because `luntil intro` reduces the Until goal to the unprovable `G ⊥`. The gate's result for this fragment is the seven refusals with their quoted messages plus the mechanism that makes a `not_closed` record unrecordable — discharged by Phase 10, obligated by `.decisions.json` |
| ≥4 registered from `LinearityDerived.lean` | 5: entries 3, 4, 5 in scope, plus 37, 38 by the stated fragment crossing |
| `tempLinearity` among them | Entry 3 |
| A US or UF proof | Entry 3 (UF, mandated), plus 15 and 27 (US) and 21 (UF) and 22 (US) |
| A Since-side mirror | Entries 5, 7, 9, 13, 24, 32 |
| Tableau-admitted entries where they exercise something hand proofs do not | None in scope; reported as a measured absence with the pipeline run named as a follow-up |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |
| 8 | 8 | 7 |
| 9 | 9 | 8 |
| 10 | 10 | 9 |

Phases within the same wave can execute in parallel. This plan is fully sequential by design, not
by omission: Phases 3–8 each add an import line to `BimodalLib.lean` and to
`BimodalLib/ProofMode/Complete.lean`, so they share file territory and serialize; Phase 2 edits a
member of the sweep's measured surface and so must follow Phase 1's re-pin; and Phases 9 and 10
each read what every earlier phase produced.

---

### Phase 1: Repair the Stale Sweep and Seed the Coverage Baseline [COMPLETED]

**Goal**: The one command runs again, gate one's recorded figures are reproduced at the current
measured-surface head rather than asserted, the pin is read from a list of provenance documents so
two reports cannot drift, and a committed per-fragment coverage baseline exists for the regression
check Phase 9 wires up.

**Tasks**:

- [x] Re-measure the surface head: `git log -1 --format=%H -- FormalSystem/Automation/ProofMode FormalSystem/Theorems/ProofMode FormalSystem/Tactic BimodalLib/Diagnostics BimodalLib/ProofMode BimodalLib/Pairing.lean specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean`. Confirm or correct the plan-time figure `f6076a09638150c409abe739a1c95dbc35e3013c`.
- [x] Run `bash scripts/proof-mode-adequacy-sweep.sh --json --pin <that head>` and record the aggregate it prints. The recorded gate-one figures to compare against are 19 entries, 15 `closed_by_rules`, 4 `closed_with_leaf_automation`, 0 non-zero `escape_size`, script 148 against hand 82, 4 wins / 2 ties / 13 losses, verdict RE-PLAN. A divergence here is a **regression finding**, recorded as such, and stops the phase for a report rather than being absorbed as a new baseline.
- [x] Measure `bash scripts/library-index.sh --check` and record its exit status and the `## Second proofs` count it reports; this is the baseline Phase 10 compares against. (The plan-time value of the committed count is 22.)
- [x] In `scripts/proof-mode-adequacy-sweep.sh`, replace the single `DOC` variable with a `DOCS` array holding the gate-one report path and the gate-two report path. Parse a pin from each path that exists; use it when exactly one distinct pin is found; `die` with both paths and both pins when two present documents disagree. A missing gate-two report is not an error at this phase — it does not exist yet.
- [x] Update the gate-one report's `- **Measured surface commit**:` provenance line to the head measured above, and add one sentence beside it recording that the figures were reproduced at this commit rather than re-taken.
- [x] Create `scripts/proof-mode-adequacy-baseline.json`, keyed by entry-module path, each value carrying `gate` (`one`/`two`), `fragment`, `entries`, `closed_by_rules`, `closed_with_leaf_automation`, `term_mode_escapes`, `not_closed`, and a `tiers` object mapping each entry's statement to `I` or `II`. Seed the three gate-one modules from the run above: `Boolean/Base.lean` 6 entries (4 by rules, 2 leaf), `ModalBoolean/Base.lean` 5 (5 by rules), `ModalTemporalBoolean/Perpetuity.lean` 8 (6 by rules, 2 leaf), zero escapes and zero `not_closed` everywhere. Give every gate-one entry tier `I`, since gate one's selection was not partitioned and its entries are not ancestors of the rules its scripts invoke. Write the file's own header comment stating that it is a committed baseline because the dataset under `/data` is gitignored.
- [x] Run `bash scripts/proof-mode-adequacy-sweep.sh --check-fields` and confirm the field tables still parse. No record field changes in this phase, so the key set must be unchanged.
- [x] Re-run `bash scripts/proof-mode-adequacy-sweep.sh --json --pin <head>` twice and `cmp` the two outputs, confirming the determinism contract still holds after the `DOCS` change.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Four files change, no Lean source among them. The gate-one aggregate is
carried from the research report (19 entries, 15/4/0, 148 against 82, 4/2/13) and from the
gate-one report's own tables; this phase re-derives it by running the sweep rather than quoting it,
and the recorded figure is what the plan compares against thereafter. The `library-index.sh --check`
baseline is deliberately unmeasured at plan time and is measured here.

**Tier Justification**: The only executable surface this phase moves is
`scripts/proof-mode-adequacy-sweep.sh`, and it is covered end to end by the two invocations the
tasks already require — `--check-fields` for the field-table parse and `--json --pin <head>` for
every other stage, including the staleness probe the edit touches.

**Files to modify**:
- `scripts/proof-mode-adequacy-sweep.sh` - `DOC` becomes a `DOCS` array; pin parsed from each present document, with a refusal on disagreement
- `scripts/proof-mode-adequacy-baseline.json` - new; the committed per-fragment coverage baseline, seeded with gate one's measured figures
- `docs/development/proof-mode-adequacy-perpetuity.md` - provenance line re-pinned to the current measured-surface head, with the reproduction recorded beside it

**Verification**:
- `bash scripts/proof-mode-adequacy-sweep.sh` exits 0 (no longer 3) and its run-A aggregate equals the recorded gate-one figures above.
- `bash scripts/proof-mode-adequacy-sweep.sh --check-fields` exits 0.
- Two `--json` runs at the same commit are byte-identical under `cmp`.
- A deliberately mismatched pin written into the gate-two report path makes the script refuse with both paths named — checked by a temporary file that is removed afterwards, not committed.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, unchanged from baseline (no `.lean` path is staged by this phase, so the pre-commit hook is a fast no-op).

---

### Phase 2: The Descent Invariant and the Widened Citation Ban [COMPLETED]

**Goal**: `BimodalLib/ProofMode/Complete.lean` computes, for each paired script, whether the
script's transitive constant closure contains its own registered statement — reporting, never
failing, because tier II rows are deliberate — and its citation ban covers every module the
gate-two selection draws from without rejecting an honest script.

**Tasks**:

- [x] Replace `def bannedNamespace : Name` with a list-valued `def bannedNamespaces : List Name` holding `FormalSystem.Theorems.Perpetuity`, `FormalSystem.Theorems.LinearityDerived`, `FormalSystem.Theorems.ConnectDerived`, `FormalSystem.Theorems.TemporalDerived`, `FormalSystem.Theorems.DiscreteUnfolding`, `FormalSystem.Theorems.Interaction` and `FormalSystem.Theorems.DedekindDerived`. Update `reproofCitationViolations` to test membership against the list. Do **not** add `FormalSystem.Theorems.Propositional`: `lleft` and `lright` emit `Propositional.orIntroL` / `orIntroR` into a script's value, so banning it would reject every honest disjunction script. Do **not** add `FormalSystem.ProofSystem.DerivedAxioms`: the paired-statement ban already covers entries 1 and 2, and the tactics' own rules legitimately carry axiom-derived helpers.
- [x] Re-elaborate all three existing gate-one entry modules under the widened list and confirm each still passes `assert_no_reference_citation`. This is the phase's own risk gate, and it must run before the phase closes: the research measurement covered the research probes, not gate one's 19 committed scripts.
- [x] Add a bounded transitive-closure helper beside `reproofCitationViolations`: starting from the script's value's `getUsedConstants`, expand each constant's own value's used constants with explicit fuel and a visited set, and return whether the paired statement name was reached. State the fuel in the docstring and make exhausting it a logged, explicit outcome rather than a silent `false`.
- [x] Add a `report_reference_descent` command that walks `reproofPairs`, skips `negativeControlName`, and logs one line per script saying whether its paired statement is in its closure, plus a summary count of ancestors against independents. It must never `throwError`: tier II rows are intended, and a failing build here would make the deliberate half of the selection unlandable.
- [x] Add `assert_reference_descent <ident>`, in the shape `assert_reference_citation` already uses, which fails unless the named script's closure does contain its paired statement — so a closure computation that silently stopped reaching through a layer cannot pass as green.
- [x] Apply `assert_reference_descent` to the existing negative control `BimodalLib.ProofMode.NegativeControl.perpetuity1Citing`, which cites its statement directly and so must be reported as descending.
- [x] Invoke `report_reference_descent` at the end of `Complete.lean`, after `assert_no_reference_citation`.
- [x] Update `BimodalLib/ProofMode/README.md`'s no-citation section: the ban is now a list of modules, and there is a second, reporting-only invariant over descent. Say explicitly what each one certifies and what it does not — a green citation check certifies that the author cited nothing, never that the derivation is independent of the reference proof.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: Two files change, and the identifier `bannedNamespace` is renamed. The
hypothesis to confirm at implementation time is that it has no reader outside
`BimodalLib/ProofMode/Complete.lean` and `BimodalLib/ProofMode/README.md`; confirm with
`grep -rn 'bannedNamespace' --include='*.lean' --include='*.md' .` before renaming, and extend the
file list if a third reader exists. The claim that the widened ban rejects no honest script is
carried from the research report, where it was measured against the research probes' own
`getUsedConstants` sets only; this phase re-measures it against gate one's committed scripts, which
is the measurement that actually matters.

**Tier Justification**: `Complete.lean` carries build invariants that run over **every** paired
script in the library and is a member of the sweep's measured surface, so a change here can fail
the build of every entry module at once and move every figure both gates quote — a cross-cutting
surface no single-module build covers.

**Files to modify**:
- `BimodalLib/ProofMode/Complete.lean` - list-valued citation ban; bounded transitive-closure helper; `report_reference_descent`; `assert_reference_descent` and its application to the negative control
- `BimodalLib/ProofMode/README.md` - the ban is a module list; the second, reporting-only descent invariant and what each invariant does and does not certify

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0. Under `--wfail` a warning is a failure, so a clean exit is the whole criterion; a `set_option` suppression is not an acceptable substitute.
- `lake env lean BimodalLib/ProofMode/Complete.lean` logs `checked 22 proof-mode script(s) for reference citation` (or whatever the live paired count is — read it, do not assume 22 if the count moved), the negative control firing, `assert_reference_descent` passing on it, and one descent line per script.
- The descent summary reports a non-zero ancestor count among gate one's own entries or explains a zero: a zero is a legitimate result for gate one's selection, and the plan's expectation is that gate one's 19 are all independent.
- `bash scripts/check-module-invariants.sh` is read **per check**: C1, C3, C4, C6, C26 and INV PASS; **C5 is held at the recorded baseline of 4 findings**, and any new C5 finding must name a path this phase touched or it is recorded as outside this task's scope.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0. This phase stages a `.lean` path, so the pre-commit hook fires; it is expected to pass because `typst-status-counts.sh` counts only `FormalSystem/`, `Tests/` and `BimodalTools/`. If it refuses, run `bash scripts/typst-sync-check.sh --fix` and add `typst/generated/status.typ` to this phase's staged set.
- The complete gate set (`bash scripts/verify-all.sh`) is **deferred to the orchestration close**; this phase's own in-dispatch obligation is the scoped set above.

---

### Phase 3: `TemporalBoolean/Base.lean` — the Linearity Block [COMPLETED]

**Goal**: Entries 1–5 exist as proof-mode scripts in a new module, each paired with its registered
statement, each carrying a `#reprove_record` and a `#compare_record`, and the module is reachable
from both aggregators.

**Tasks**:

- [x] Create `BimodalLib/ProofMode/TemporalBoolean/Base.lean` with the standard copyright header, the imports `BimodalLib.Diagnostics.Emit`, `BimodalLib.Theorems.TemporalBoolean.Base` and `FormalSystem.Automation.ProofMode`, and a module docstring that states the fragment, the two tiers and their meaning, the no-`lstart` convention (it emits "'lstart' tactic does nothing" from `linter.unusedTactic` against a closed registered statement, and this library builds under `--wfail`), and that every entry in this module is a rule home rather than an adequacy result.
- [x] Create `BimodalLib/ProofMode/TemporalBoolean/README.md` following the three sibling fragment READMEs, naming each module in the directory and what it holds.
- [x] Write entries 1–5 in the order the selection table gives, each as `#reprove_record <name> stage "reprove" outcome "..." failure "..." escape N in` followed by `reprove <statement> as <name> := by ...`, then `#compare_record <name> <statement> kind "hand"`. Script names are lowerCamelCase with the `pm` prefix, following gate one (`pmTempLinearity`, `pmTempLinearityPast`, `pmLinearSince`, and so on) — C26 flags a non-trailing underscore in a `def` name, and `reprove` declares a `def`.
- [x] Use `noncomputable reprove` for any entry whose script reaches `lclose`: a plain `reprove` fails with "failed to compile definition … depends on 'tautologyDerivableFc'', which is 'noncomputable'". This is measured, not speculative.
- [x] Open each script with `intro` over the registered statement's own binders, then `lintro`; never `lstart`.
- [x] For each entry, record the measured outcome honestly: `closed_by_rules`, `closed_with_leaf_automation`, `term_mode_escape` with its size, or `not_closed` with a failure class. Research measured entries 3, 4 and 5 closing by rules at 12, —, 12 invocations and entries 1 and 2 closing by rules; confirm each rather than copying the figure in.
- [x] Add a second descent control: `assert_reference_descent BimodalLib.ProofMode.TemporalBoolean.pmTempLinearity` in `Complete.lean`. Unlike the existing control it cites nothing directly, so it tests that the closure reaches a statement through a tactic's emitted rule — which is the case the invariant exists for.
- [x] Add `import BimodalLib.ProofMode.TemporalBoolean.Base` to `BimodalLib/ProofMode/Complete.lean` (in its import block) and to `BimodalLib.lean` (in alphabetical position). C6 fails on an unreachable live module, so both lines are required, not optional.
- [x] Add the new module to the sweep's `MEASURED` array, in `Complete.lean`'s import order.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Five entries, one new module, one new README, three edited files. The
assertion that all five are ancestors is carried from the research report's measured closure over
198 `FormalSystem.Theorems.ProofMode` declarations; Phase 2's `report_reference_descent` confirms
or corrects each one at implementation time, and a row the invariant reports as independent moves
to tier I in the report rather than being argued back into tier II.

**Tier Justification**: The only elaboration surface this phase moves is the new entry module plus
two import lines, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib`
compiles every one of them together with every consumer of the aggregators they edit.

**Files to modify**:
- `BimodalLib/ProofMode/TemporalBoolean/Base.lean` - new; entries 1-5
- `BimodalLib/ProofMode/TemporalBoolean/README.md` - new; the fragment directory's own README, following the three siblings
- `BimodalLib/ProofMode/Complete.lean` - import the new module; add the second `assert_reference_descent` control
- `BimodalLib.lean` - import the new module, so C6 does not report it unreachable
- `scripts/proof-mode-adequacy-sweep.sh` - append the new module to `MEASURED` in import order
- `BimodalLib/INDEX.md` - the `## Second proofs` count and table are generated from `reprove` rows and go stale the moment this phase lands; regeneration is deferred to Phase 10 because `library-index.sh --check` is a verify-all/CI step, not a commit-blocking hook

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0.
- `lake env lean BimodalLib/ProofMode/TemporalBoolean/Base.lean` emits exactly 10 records (5 reprove, 5 compare) and no error.
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes `assert_no_reference_citation` with the paired count risen by 5, and both `assert_reference_descent` controls pass.
- `bash scripts/check-module-invariants.sh --no-build` read per check: C4, C6, C8, C23, C26 PASS; **C5 held at the recorded baseline of 4** (regeneration of `BimodalLib/INDEX.md` is Phase 10's, so no new C5 finding is expected from this phase).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2.

---

### Phase 4: `TemporalBoolean/Base.lean` — the Until/Since Rule-Home Block [COMPLETED]

**Goal**: Entries 6–13 join the same module, giving every Until and Since introduction, contraction
and expansion rule a measured home, together with the past step rule, the `lsometimes` elimination
and the `lprogress` refusal.

**Tasks**:

- [x] Append entries 6–13 to `BimodalLib/ProofMode/TemporalBoolean/Base.lean`, in the selection table's order, in the same three-line shape as Phase 3, under their own `/-! ### ... -/` section headings.
- [x] Give entry 11 (`leadsToTransRule`, `lprogress trans`) a real attempt with budget before recording a failure. Research measured the tactic refusing with "the supplied first step has a different leads-to form than the goal"; try unwrapping the `G`-scoped second premise inside the mode before the tactic sees it. If it still refuses, record `outcome "not_closed"` with a failure class naming a missing tactic form for a rule that exists, and quote the refusal message verbatim in the module's section docstring — the refusal is this entry's measurement, not a gap in it. *(deviation: altered — the refusal did not reproduce. `lprogress trans using h1` is accepted against this goal; entry 11 closes by the rules in 5 invocations and records `closed_by_rules`, so no `not_closed` row was written. The superseded refusal is recorded in the module docstring and the report.)*
- [x] Where a script needs a disjunction introduction, use `lleft` / `lright`; note in the section docstring that these emit `Propositional.orIntroL` / `orIntroR` into the script's value, which is why `FormalSystem.Theorems.Propositional` is deliberately absent from the citation ban.
- [x] Record each entry's measured outcome and failure class honestly, as in Phase 3.
- [x] Re-run the module's elaboration and confirm the record count rises to 26 (13 reprove, 13 compare).

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Eight entries added to one existing module; no new file. One entry
(`leadsToTransRule`) is expected to record `not_closed` on the strength of a measured refusal in
the research report; confirm by re-running the attempt rather than by copying the verdict, and
record a closing script instead if the unwrapping route works.

**Tier Justification**: One module gains declarations and no signature anywhere changes, so
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` plus
`lake env lean` on that module covers the whole blast radius.

**Files to modify**:
- `BimodalLib/ProofMode/TemporalBoolean/Base.lean` - entries 6-13 appended
- `BimodalLib/INDEX.md` - the generated `## Second proofs` count moves again; regeneration deferred to Phase 10, as in Phase 3

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0.
- `lake env lean BimodalLib/ProofMode/TemporalBoolean/Base.lean` emits 26 records and no error.
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes both invariants with the paired count risen by 8.
- Every entry recorded `not_closed` carries a failure class and a quoted message in its section docstring.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2.

---

### Phase 5: `TemporalBoolean/Connect.lean` — the Independent Base Block [COMPLETED WITH EXCLUSIONS]

**Goal**: Entries 18–20 exist in a new module — two independent `TemporalDerived` rows and the
backward unfolding table, the Base-class half of the honest length comparison — and the four
`ConnectDerived` rows selected for this module are closed as reasoned exclusions carrying their own
measured refusals, which is the gate's result for that fragment.

**SETTLED** (Phase 5): this phase was blocked on a user decision; the decision is recorded in
`specs/948_proof_mode_reprove_temporal_slice/.decisions.json` and the route below is that decision
carried through. **Route taken**: accept the `ConnectDerived` floor break, report the seven
refusals with their quoted tactic messages as the gate's result, add no preservation rule, and
leave the diagnostics record apparatus unchanged. Nothing about this phase remains open; the two
routes the decision declined are recorded under **Routes declined** below so a later reader can see
they were weighed rather than missed.

- **What was measured**: Four of this phase's seven entries — 14 `ConnectDerived.connectPast`, 15
  `ConnectDerived.connectFuture`, 16 `ConnectDerived.fHImp`, 17 `ConnectDerived.untlBotFalseThm` —
  cannot be written in the proof mode at all, and the plan's prescribed fallback for a
  non-closing entry (`record outcome "not_closed"` with a failure class) is **not executable**.
  Entries 18, 19 and 20 landed green and are committed; the module exists with three entries and
  emits 6 records.

- **What was tried**, per entry, with the tactic's own refusal:
  - 15 `connectFuture` (`φ → GPφ`): `ltemporal_intro future using [] keeping [hp]` →
    *"`keeping` carries only G, □-scoped facts into the G scope; φ needs its own preservation
    rule"*.
  - 14 `connectPast` (`φ → HFφ`): the same refusal for the H scope.
  - 16 `fHImp` (`F(Hψ) → ψ`): `ltemporal_cases h using [] as hb` →
    *"expected a strict future or past eventuality goal"* (the goal `ψ` is not eventual).
  - 17 `untlBotFalseThm` (`U(X,⊥) → ⊥`): `lclose` →
    *"lclose cannot close this leaf: its propositional skeleton is not a tautology"*;
    `ltemporal_cases` → *"expected a strict future or past eventuality goal"*; `luntil expand`,
    which would open the Until fact, requires `FrameClass.ZTime ≤ fc` and this statement is
    schematic.
  - The three further in-scope `ConnectDerived` rows not selected were tested as substitutes and
    fail the same two ways: `discretePropagateBwd` on the preservation-rule refusal, and
    `discreteSymmFwd`/`discreteSymmBwd` because `luntil intro` reduces the Until goal to `G ⊥`,
    which is unprovable. **All seven in-scope `ConnectDerived` rows are unprovable in the mode as
    it stands.**

- **Why it's stuck**, two independent causes, both measured:
  1. **No preservation rule enters a time scope with a plain fact.**
     `FormalSystem/Automation/ProofMode/Carrying.lean`'s carrying table has rows for G- and
     □-scoped sources and none for an unscoped formula — which is precisely the connection
     principle (US/NP) these statements *are*. The mode cannot state them.
  2. **`not_closed` is structurally unrecordable from an entry module.** `reprove X as Y := t`
     (`BimodalLib/Pairing.lean`) elaborates `t` against the registered statement's type and
     throws on an unresolved metavariable, so an entry with no proof is not a declaration, has no
     `ReproofEntry` pairing row, and emits no record; `#reprove_record … in <command>` requires an
     enclosed command that elaborates. The `not_closed` outcome in
     `BimodalLib/Diagnostics/Record.lean` is therefore unreachable from an entry module, and the
     zero-sorry gate (C3) forecloses the only other route. A coverage figure read off the dataset
     counts only entries that closed.

- **Route taken** (recorded decision): **accept the floor break.** The task description mandates
  "at least four entries registered from each of `TemporalDerived.lean`, `ConnectDerived.lean` and
  `LinearityDerived.lean`". With all seven in-scope `ConnectDerived` rows unprovable, that floor
  cannot be met by any landable entry. The plan's own contingency says to "say so in the report
  rather than substituting an easier entry silently" — this is that case. The refusals are a
  stronger result than four more closing scripts would have been, so they become the gate's result
  for this fragment. **Obligation attached to the decision**, discharged by Phase 10: the report
  carries each of the **seven** in-scope rows' own refusal with the refusing tactic's quoted
  message, plus the mechanism that makes a `not_closed` outcome unrecordable, so a later reader can
  check the floor was broken on measured evidence rather than abandoned.

- **Routes declined**, recorded so the decision is checkable:
  1. **Add the preservation rule here.** The description allows a small missing rule to be added
     in this task. A carrying row for a plain fact into the G/H scope would unblock entries 14,
     15 and `discretePropagateBwd`. It is **not** small: it is the US/NP connection principle, it
     lands in `FormalSystem/{Theorems,Automation}/ProofMode/`, and the dispatch's territory block
     declares a concurrent sibling task holding file scope over exactly those paths. Taking it
     would collide. Declined; named in Phase 10's missing-rule list with a proposed follow-up.
  2. **Make `not_closed` recordable** by giving the diagnostics layer a declaration-free emitter.
     That is a change to the record apparatus, which this plan's Non-Goals forbid and the sweep's
     bidirectional field assertion against `docs/reference/diagnostics.md` would have to be
     re-checked against. Declined; named in Phase 10's missing-rule list with a proposed
     follow-up, and reported as an apparatus finding in its own right.

- **Prohibited workarounds, and why each was rejected rather than overlooked**:
  - No `sorry`, no `def X := True`, no vacuous placeholder.
  - **No term-mode escape through a restating lemma.** `FormalSystem/Theorems/ContextualProofs.lean`
    holds `connectFutureCtx` and `untilFCtx`, which would close entries 15 and 17 as raw term
    escapes, and that module is **not** currently in `bannedNamespaces`. Citing it is the exact
    evasion the ban's own docstring names — "citing a lemma that restates the reference is the
    same evasion as citing the reference" — so the honest consequence is to widen the ban to
    `FormalSystem.Theorems.ContextualProofs`, not to escape through it. **Disposition, now
    decided**: no script takes that route, so no evasion occurred and nothing needs undoing; the
    ban is not widened here, because the list lives in `BimodalLib/ProofMode/Complete.lean` and
    widening it would re-elaborate all 19 gate-one scripts against the new list — Phase 2's work,
    and Phase 2 is closed. Phases 6-8 each verify mechanically that no new module names the module
    at all, and Phase 10 carries widening the ban as a proposed follow-up. See `## Decisions`.
  - No substituting an easier in-fragment entry for a mandated one: all seven candidates were
    tested, so there is no easier one to substitute.

**Tasks**:

- [x] Create `BimodalLib/ProofMode/TemporalBoolean/Connect.lean` with the standard header, the same three imports, and a module docstring stating that every entry here is independent of the rules its script invokes, so these rows carry the length comparison, and that three of the four `ConnectDerived` rows have term reference proofs and therefore a `hand_proof_length` of 0 — an automatic loss that is reported as such, never hidden by a ratio.
- [x] Write entries 14–20 in the selection table's order, in the Phase 3 shape. *(deviation: altered, and now settled — entries 18, 19, 20 landed; entries 14, 15, 16, 17 are unprovable in the mode and `not_closed` is unrecordable, so they are closed as reasoned exclusions rather than left open. See SETTLED above and `#### Reasoned Exclusions` below.)*
- [x] For entries 15, 16 and 17, record the zero denominator explicitly in the section docstring *(deviation: skipped, and now settled — those three entries did not land, so there is no compare record to carry a zero denominator; the refusals with their quoted messages are recorded in the module docstring instead, and the zero-denominator point survives only for the rows that did land.)*
- [x] Use `lleft` / `lright` on entry 18's disjunction goal and record in its docstring whether this is the in-fragment home the pair was missing — the answer decides whether missing-selection item 4 is discharged here or carried forward.
- [x] Add `import BimodalLib.ProofMode.TemporalBoolean.Connect` to `BimodalLib/ProofMode/Complete.lean` and to `BimodalLib.lean`; append the module to the sweep's `MEASURED` array in import order; add its row to `BimodalLib/ProofMode/TemporalBoolean/README.md`.
- [x] Record the four exclusions and their evidence in the `#### Reasoned Exclusions` table below, and confirm the module docstring already quotes each refusal verbatim *(landed: `BimodalLib/ProofMode/TemporalBoolean/Connect.lean`'s module docstring carries all four refusal messages and the unrecordable-`not_closed` mechanism)*.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Entry 14, `FormalSystem.Theorems.ConnectDerived.connectPast` (`φ → HFφ`) | The mode cannot state it: `FormalSystem/Automation/ProofMode/Carrying.lean`'s carrying table has rows for G- and □-scoped sources and none for an unscoped formula, which is precisely the US/NP connection principle this statement *is*. Adding that row is declined by the recorded decision and collides with a concurrent sibling's territory. | `ltemporal_intro past using [] keeping [hp]` → *"`keeping` carries only G, □-scoped facts into the G scope; φ needs its own preservation rule"*, quoted in `BimodalLib/ProofMode/TemporalBoolean/Connect.lean`'s module docstring; `.decisions.json` |
| Entry 15, `FormalSystem.Theorems.ConnectDerived.connectFuture` (`φ → GPφ`) | Same missing carrying row, future scope. | `ltemporal_intro future using [] keeping [hp]` → the same refusal, quoted in the module docstring |
| Entry 16, `FormalSystem.Theorems.ConnectDerived.fHImp` (`F(Hψ) → ψ`) | No Until elimination applies: the goal `ψ` is not eventual, so the one rule that opens the eventuality refuses the goal shape. | `ltemporal_cases h using [] as hb` → *"expected a strict future or past eventuality goal"*, quoted in the module docstring |
| Entry 17, `FormalSystem.Theorems.ConnectDerived.untlBotFalseThm` (`U(X,⊥) → ⊥`) | Nothing eliminates an Until at an arbitrary frame class: the leaf closer refuses a non-tautologous skeleton, the eventuality rule refuses the goal, and the expansion rule requires `FrameClass.ZTime ≤ fc` while this statement is schematic. | `lclose` → *"lclose cannot close this leaf: its propositional skeleton is not a tautology"*; `ltemporal_cases` → *"expected a strict future or past eventuality goal"*; `luntil expand` refused on the frame-class side condition — all quoted in the module docstring |
| The prescribed `not_closed` fallback for all four | Structurally unrecordable from an entry module, so there is no record to write and nothing a later dispatch could pick up. | `BimodalLib/Pairing.lean:76` elaborates the script against the registered statement's type; `BimodalLib/Diagnostics/Emit.lean:561-563` requires an enclosed elaborating `command`; gate C3 forbids `sorry`; corroborated by `scripts/proof-mode-adequacy-baseline.json` recording `not_closed: 0` on all three gate-one modules |

No follow-up is tracked for these items, which is the defining property of a reasoned exclusion:
the decision is made and will not be revisited. What *is* tracked is separate and belongs to
Phase 10 — the missing preservation rule, the missing Until elimination at an arbitrary frame
class, and a declaration-free record emitter each enter the missing-rule list with a proposed
follow-up description, because those are rule-set and apparatus gaps the gate exists to find.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Seven entries were hypothesized; **three landed and four are excluded**, one
new module, four edited files. The overcount is closed by the `#### Reasoned Exclusions` table
above, which is where that confirmation belongs. The tier-I classification of all three landed
entries was confirmed by `report_reference_descent`, and entries 16, 17 and 19's hypothesized tiers
are now moot for 16 and 17.

**Tier Justification**: One new module plus import lines, with no signature change, is covered by
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` together with
`lake env lean` on the new module.

**Files to modify**:
- `BimodalLib/ProofMode/TemporalBoolean/Connect.lean` - new; entries 18-20 landed, entries 14-17 excluded with their refusals recorded in the module docstring
- `BimodalLib/ProofMode/Complete.lean` - import the new module
- `BimodalLib.lean` - import the new module
- `scripts/proof-mode-adequacy-sweep.sh` - append the new module to `MEASURED` in import order
- `BimodalLib/ProofMode/TemporalBoolean/README.md` - add the new module's row
- `BimodalLib/INDEX.md` - generated `## Second proofs` moves; regeneration deferred to Phase 10

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0.
- `lake env lean BimodalLib/ProofMode/TemporalBoolean/Connect.lean` emits **6** records and no error (3 entries landed, 2 records each; the 14 this criterion originally asserted presupposed all seven entries landing).
- The module docstring quotes each of the four excluded entries' refusal messages verbatim, and states the mechanism that makes a `not_closed` record unrecordable. *(met)*
- `grep -n 'ContextualProofs' BimodalLib/ProofMode/TemporalBoolean/Connect.lean` returns nothing: no entry escaped through the restating lemmas the citation ban does not cover.
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes both invariants with the paired count risen by **3**.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2.

---

### Phase 6: `TemporalBoolean/ZTime.lean` — the Discrete-Unfolding Block [COMPLETED WITH EXCLUSIONS]

**Goal**: Entries 21–28 exist in a new module: the expansion and contraction rules at integer time,
the forward induction rule, the future step rule through its noncomputable leaf route, the one
registered home for the Until induction rule, and three independent tactic-bodied rows.

**Tasks**:

- [x] Create `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` with the standard header, imports `BimodalLib.Diagnostics.Emit`, `BimodalLib.Theorems.TemporalBoolean.ZTime` and `FormalSystem.Automation.ProofMode`, and a module docstring stating the frame class, the two tiers present, and that entries 21 and 22 are the two largest measured wins so far and are nevertheless tier II.
- [x] Write entries 21–28 in the selection table's order, in the Phase 3 shape. *(deviation: altered — seven of the eight landed, in the table's order as D1–D7; entry 27 `dfSchema` is excluded, see `#### Reasoned Exclusions`. The phase's own exclusion route, prescribed below for "any entry that did not close", is the one taken; the entry it applies to is 27 rather than the budgeted 26.)*
- [x] Declare entry 25 as `noncomputable reprove`; its script is `intro`, `lstep future using []`, `lclose`, and a plain `reprove` fails with the `tautologyDerivableFc'` noncomputability error. *(confirmed by compile: the plain form fails with exactly that message, measured again here rather than carried from the report.)*
- [x] Give entry 26 (`noBlockingTriple`, `luntil induction`) real budget: the rule applies and opens two obligations — the one-step premise now and the same premise under strict `G` — and research measured neither as a propositional leaf. Try the temporal step rules on each obligation before giving up. **On failure, do not attempt to record `outcome "not_closed"` — it is structurally unrecordable** (see `### Research Integration`): an entry that does not close is not a declaration, has no pairing row, and emits no record at all. Instead close entry 26 as a reasoned exclusion in this phase's own `#### Reasoned Exclusions` table, with the surviving obligation named and the refusing tactic's message quoted verbatim in the module docstring, and mark this phase `[COMPLETED WITH EXCLUSIONS]` rather than `[COMPLETED]`. Gate two has no verdict, so a recorded refusal here is a result, not a blocker — but it is recorded in the plan and the module docstring, never in the dataset. *(deviation: altered — the budget was spent and the rule does refuse in substance, but the entry **landed anyway** by a different rule, so it is a record and not an exclusion. `luntil induction h` is accepted and hands back `X(p ∨ (q ∧ C)) → C` now and under strict `G`; three measured refusals block both: `lcases hX as h₁ h₂` → "lcases expected an object conjunction or disjunction", `ltemporal_cases hX using [] as hb` → "expected a strict future or past eventuality goal", and `ltemporal_intro future using [] keeping [h]` → "`keeping` carries only G, □-scoped facts into the G scope; q.untl p needs its own preservation rule". `luntil expand` then closes the statement in 13 invocations against 15 hand. The surviving findings — `luntil induction` has no registered home it can close, and the missing `X(A ∨ B) → (X A ∨ X B)` split — go to Phase 10's missing-rule list.)*
- [x] Record each entry's measured outcome and failure class honestly. The three recordable outcomes are `closed_by_rules`, `closed_with_leaf_automation` and `term_mode_escape`; a fourth that does not close is an exclusion, not a record. *(six `closed_by_rules`, one `closed_with_leaf_automation`/`missing_rule` (entry 25), no term escapes, one exclusion.)*
- [x] Add the imports to `BimodalLib/ProofMode/Complete.lean` and `BimodalLib.lean`; append the module to the sweep's `MEASURED` array in import order; add its row to the directory README.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Entry 27, `FormalSystem.Theorems.DiscreteUnfolding.dfSchema` (`(Hφ ∧ φ ∧ F⊤) → F(Hφ)`) | **No carrying rule enters an `X` scope with a past-scoped fact.** DF is a discrete one-step transport — at the immediate successor every earlier time is `≤` the present, so `Hφ ∧ φ` now yields `Hφ` there and nowhere further out. The carrying table has `G → G`, `G → X`, `H → H`, `H → Y` and the four `□`/`◇` rows, and no `H → X` row; nor could it have one, because the sound rule is the *conjunction* `(Hφ ∧ φ) → X(Hφ)`, which is `prevAllPast` composed with `Axiom.enrichment_until` and not a carrying rule at all. The two routes round it also refuse. | `luntil contract`, `lleft`, `lstep future using [] keeping [hH] as hk` → *"`keeping` carries only G-scoped facts into the X scope; φ.allPast needs its own preservation rule"*; `ltemporal_cases hF using [] keeping [hH] as hb hk` → *"`keeping` carries only G, □-scoped facts into the G scope; φ.allPast needs its own preservation rule"* (a refusal the mode is **right** to make — the `F⊤` witness is not the successor and `Hφ` does not survive to an arbitrary future point without `Gφ`); `luntil intro` on the eventual goal is a measured no-op loop, leaving `G ⊤` beside the unchanged original goal. All three quoted in `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean`'s module docstring |
| The prescribed `not_closed` fallback for entry 27 | Structurally unrecordable from an entry module, exactly as Phase 5 recorded: there is no record to write and nothing a later dispatch could pick up. | `BimodalLib/Pairing.lean:76`; `BimodalLib/Diagnostics/Emit.lean:561-563`; gate C3 forbids `sorry` |

No follow-up is tracked for the exclusion itself. What *is* tracked belongs to Phase 10's
missing-rule list: the **discrete one-step past transport** `(Hφ ∧ φ) → X(Hφ)` this entry needs,
the `X(A ∨ B) → (X A ∨ X B)` split entry 26's induction obligation needs, and the observation
that `luntil induction` has exactly one applicable registered statement in scope and refuses it,
so the rule is unexercised by the whole results library.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Eight entries hypothesized; **seven landed and one is excluded**, one new
module, four edited files — the predicted count, with the predicted *identity* wrong. The
hypothesis named entry 26 as the expected failure; the measurement reversed it, landing 26 and
excluding 27 (`#### Reasoned Exclusions`). Entry 25's need for `noncomputable reprove` was
re-measured and held. All seven landed entries' tier hypotheses were confirmed by
`report_reference_descent`: D1–D5 ancestor, D6 and D7 independent, over 44 paired scripts (18
ancestor, 26 independent), with no tier correction needed in this phase.

**Tier Justification**: One new module plus import lines, with no signature change, is covered by
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` together with
`lake env lean` on the new module.

**Files to modify**:
- `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` - new; entries 21-28
- `BimodalLib/ProofMode/Complete.lean` - import the new module
- `BimodalLib.lean` - import the new module
- `scripts/proof-mode-adequacy-sweep.sh` - append the new module to `MEASURED` in import order
- `BimodalLib/ProofMode/TemporalBoolean/README.md` - add the new module's row
- `BimodalLib/INDEX.md` - generated `## Second proofs` moves; regeneration deferred to Phase 10

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0. *(met: `GUARD_EXIT=0`, 3085 jobs, zero `error:` lines; the unscoped full `lake build` also exits 0 at 3039 jobs.)*
- `lake env lean BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` emits **16** records and no error if all eight entries land, or **14** if entry 26 is excluded. No value in between is acceptable: each entry contributes exactly two records or none at all, so an odd or intermediate count means a half-measured entry, which the sweep refuses. *(met at **14**, exit 0 — seven entries, two records each. The 14 arises from a different exclusion than the one the criterion named, and the criterion's real content, the even/complete-entry parity, holds.)*
- Entry 21's and entry 22's compare records are re-measured here; the research figures (7 against 38, and 6 against 29) are the comparison, and a divergence is recorded as a finding about the rule set having moved, not silently adopted. *(met with no divergence: `unfoldForward` 7 against 38, ratio 0.184; `z1Schema` 6 against 29, ratio 0.206 — both exact.)*
- Any entry that did not close is in this phase's `#### Reasoned Exclusions` table with its surviving obligation named and the refusing tactic's message quoted in the module docstring — not recorded as `not_closed`, which is unrecordable. *(met for entry 27.)*
- `grep -n 'ContextualProofs' BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` returns nothing. *(met: exit 1, no output.)*
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes both invariants with the paired count risen by 8, or by 7 with entry 26 excluded. *(met at **+7**: 44 paired scripts checked for reference citation, up from 37; `report_reference_descent` reports 18 ancestor / 26 independent / 0 exhausted over 44, and both `assert_reference_descent` controls pass. Run via `-- build BimodalLib` rather than a bare `lake env lean`, because `Complete.lean` needs the new module's `.olean`.)*
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2. *(met: exit 0, `MISMATCH_COUNT=0`.)*
- **Batch gate deferral**: this dispatch is one `implement` phase inside a multi-task /orchestrate batch, so the complete gate set is deferred to the once-per-batch close (`verify-deploy.sh`) and was not independently run here. The scoped discharge is recorded under Phase 9's notes, which run `verify-touched.sh --task-dir` over this task's own touched paths once all script phases have landed.

---

### Phase 7: `TemporalBoolean/Perpetuity.lean` — Gate One's Inheritance [COMPLETED]

**Goal**: Entries 29–33 exist in a new module: the five Perpetuity supporting lemmas filed at
`TemporalBoolean` that gate one's report named as gate two's inheritance, all independent, all with
tactic reference proofs, and the densest honest brevity rows in the pool.

**Tasks**:

- [x] Create `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` with the standard header, the same three imports as Phase 3's module, and a module docstring recording that gate one's report assigned these rows here by name, that all five are independent of the rules their scripts invoke, and that they are therefore the rows on which the brevity comparison is both honest and informative.
- [x] Write entries 29–33 in the selection table's order, in the Phase 3 shape.
- [x] For entries 29 and 30, and again for 31 and 32, state in the section docstrings whether the mode reproduces the library's own duality and future-to-past symmetry, or whether the past-side script is materially longer. Either answer is a finding the report carries. *(both answered, and the two pairs answered **differently**: the `△` pair is symmetric on both sides at 4 against 23 twice (ratio 0.173), while the K pair splits — `futureKDist` 6 against 20 (0.3, a win) and `pastKDistFromFuture` 6 against **4** (1.5, a loss). The two scripts are identical bar the direction keyword, so the loss measures the reference proof, not the mode: the library's past row is four tactics because reflecting the future row it already has is the cheapest proof in the module. This **overturns** the reading the earlier modules invited — that past-side rows are the mode's best wins — and names the real variable: primitiveness on the mode's side decides the script, factoring on the library's side decides the ratio.)*
- [x] Record each entry's measured outcome and failure class honestly. *(three `closed_with_leaf_automation`/`missing_rule` — entries 29, 30, 33, all three carried by `lclose` on a propositional leaf rather than by a temporal rule — and two `closed_by_rules`; no term escapes, no exclusions.)*
- [x] Add the imports to `BimodalLib/ProofMode/Complete.lean` and `BimodalLib.lean`; append the module to the sweep's `MEASURED` array in import order; add its row to the directory README. *(inserted in alphabetical position, before `ZTime`, in all three; `MEASURED` reordered to match the import order rather than appended after it.)*

#### An unplanned finding: `ltemporal_intro always` needs a vacuous `keeping []`

Not an exclusion and not a rule gap — a defect in the tactic's surface syntax, found because
three of this phase's five entries need the `△` scope. `ltemporal_intro always` is reachable
**only** through the `keeping` form. The plain `using`-only form
(`FormalSystem/Automation/ProofMode/Modal.lean:302`) routes through a direction parser accepting
`future` and `past` only and refuses `always` with *"expected `future` or `past`"*; the `keeping`
form (`Temporal.lean:447`, parser at `Temporal.lean:501-507`) routes through a second parser that
does accept it. So every `△` introduction here carries a vacuous `keeping []`, and the user
guide's own example passes a non-empty `keeping` list and so never exhibits the restriction.
Carried to Phase 10's follow-up section as a syntax defect, distinct from the missing-rule list.

**Timing**: 1.5 hours

**Depends on**: 6

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Five entries, one new module, four edited files — **confirmed exactly**, with
no exclusions and no overcount. The tier-I classification of all five was carried from the
research report's measured closure and `report_reference_descent` **confirmed all five as
independent**, over 49 paired scripts (18 ancestor, 31 independent), so every brevity row in this
module is an adequacy result.

**Tier Justification**: One new module plus import lines, with no signature change, is covered by
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` together with
`lake env lean` on the new module.

**Files to modify**:
- `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` - new; entries 29-33
- `BimodalLib/ProofMode/Complete.lean` - import the new module
- `BimodalLib.lean` - import the new module
- `scripts/proof-mode-adequacy-sweep.sh` - append the new module to `MEASURED` in import order
- `BimodalLib/ProofMode/TemporalBoolean/README.md` - add the new module's row
- `BimodalLib/INDEX.md` - generated `## Second proofs` moves; regeneration deferred to Phase 10

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0. *(met: `GUARD_EXIT=0`, zero `error:` lines; the unscoped full `lake build` also exits 0 at 3039 jobs, and both new modules' `.olean` files are newer than their sources.)*
- `lake env lean BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` emits 10 records and no error. An entry that does not close contributes no record and is closed as a reasoned exclusion in a `#### Reasoned Exclusions` table added to this phase, with the phase marked `[COMPLETED WITH EXCLUSIONS]`; `not_closed` is unrecordable and must not be attempted. *(met at exactly **10**, exit 0; no exclusion table needed. One intermediate state is worth recording: a tactic error inside a `reprove` body does **not** suppress the records — Lean's error recovery completes the declaration through `sorryAx` and both records are still emitted. The 10-record count is therefore not by itself evidence of five clean entries; the five `reprove` rows' `axioms` fields were read individually and all are `[propext, Classical.choice, Quot.sound]` with no `sorryAx`.)*
- `grep -n 'ContextualProofs' BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` returns nothing. *(met: exit 1, no output.)*
- `report_reference_descent` reports all five as independent; any row it reports as an ancestor is moved to tier II in the report. *(met: all five independent, no tier correction.)*
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes both invariants with the paired count risen by 5. *(met at **+5**: 49 paired scripts checked for reference citation, up from 44; 18 ancestor / 31 independent / 0 exhausted; both `assert_reference_descent` controls pass. Run via `-- build BimodalLib`, as in Phase 6.)*
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2. *(met: exit 0, `MISMATCH_COUNT=0`.)*
- **Batch gate deferral**: as in Phase 6 — the complete gate set is deferred to the once-per-batch close and was not independently run here; the scoped `verify-touched.sh --task-dir` discharge is recorded under Phase 9.

---

### Phase 8: The Rest of `ModalTemporalBoolean`, and the Boolean Fragment Crossing [COMPLETED]

**Goal**: Entries 34–36 exist in a new `ModalTemporalBoolean` module covering the rows gate one
left out, and entries 37–38 exist in a new `Boolean` module that meets the `LinearityDerived` floor
and gives `lleft` and `lright` their only registered home — without touching gate one's own entry
module.

**Tasks**:

- [x] Create `BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean` with the standard header, imports `BimodalLib.Diagnostics.Emit`, `BimodalLib.Theorems.ModalTemporalBoolean.Base` and `FormalSystem.Automation.ProofMode`, and a docstring stating that it covers the registered rows of this fragment that gate one's Perpetuity-section module did not, and naming entry 34 as the longest independent tactic reference proof in the pool.
- [x] Write entries 34–36 in the selection table's order, in the Phase 3 shape. Entry 34's scripts will need the scope chain's carrying form (`ltemporal_intro … keeping`); use it and record its use in `distinct_tactics`. *(all three landed; entry 34 does use `ltemporal_intro … keeping`, and `distinct_tactics` records it.)*
- [x] Create `BimodalLib/ProofMode/Boolean/Linearity.lean` with the standard header, imports `BimodalLib.Diagnostics.Emit`, `BimodalLib.Theorems.Boolean.Base` and `FormalSystem.Automation.ProofMode`, and a docstring stating plainly why two Boolean-fragment rows sit in a temporal gate: the `LinearityDerived` floor cannot be met inside the stated fragments, only three of its rows are registered in scope, and these two are declared in the same module. Say that the crossing is reported in the gate's own report rather than passed off as in-fragment, and that it also gives `lleft` and `lright` their first registered home.
- [x] Write entries 37–38 in that module. Do **not** add them to `BimodalLib/ProofMode/Boolean/Base.lean`: the sweep aggregates over its `MEASURED` array, so an entry added there would move gate one's recorded 19-entry, 148-against-82 aggregate. *(both landed in `BimodalLib/ProofMode/Boolean/Linearity.lean`; `git diff --stat` against the starting commit over gate one's three entry modules is empty, so the 19-entry aggregate is untouched.)*
- [x] Record each entry's measured outcome and failure class honestly. *(all five `closed_by_rules`, no leaf automation, no term escapes, no exclusions. One correction against the plan's expectation: entry 36 `bridge2` was budgeted as a `lclose` row and is not — see the measured refusal recorded in its section docstring.)*
- [x] Add both imports to `BimodalLib/ProofMode/Complete.lean` and `BimodalLib.lean`; append both modules to the sweep's `MEASURED` array in import order; add a `ModalTemporalBoolean/Base.lean` row to `BimodalLib/ProofMode/ModalTemporalBoolean/README.md` and a `Linearity.lean` row to `BimodalLib/ProofMode/Boolean/README.md`; add a `TemporalBoolean/` row to `BimodalLib/ProofMode/README.md`'s path table, which currently names only three fragments. *(both inserted in alphabetical position in both aggregators; `MEASURED` reordered to the import order rather than appended after it; all four README edits landed, including the missing `TemporalBoolean/` row in `BimodalLib/ProofMode/README.md`.)*

**Timing**: 1.5 hours

**Depends on**: 7

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Five entries, two new modules, six edited files — **confirmed exactly**, no
exclusions. `report_reference_descent` confirmed entries 35 and 36 as independent, so this plan's
two hypotheses held and no row moved tier; entry 34's carried classification held too. Over 54
paired scripts: 18 ancestor, 36 independent, 0 exhausted.

**Tier Justification**: Two new modules plus import lines, with no signature change, are covered by
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` together with
`lake env lean` on each new module.

**Files to modify**:
- `BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean` - new; entries 34-36
- `BimodalLib/ProofMode/Boolean/Linearity.lean` - new; entries 37-38, kept out of gate one's own entry module
- `BimodalLib/ProofMode/Complete.lean` - import both new modules
- `BimodalLib.lean` - import both new modules
- `scripts/proof-mode-adequacy-sweep.sh` - append both modules to `MEASURED` in import order
- `BimodalLib/ProofMode/README.md` - add the `TemporalBoolean/` row to the path table
- `BimodalLib/ProofMode/ModalTemporalBoolean/README.md` - add the new module's row
- `BimodalLib/ProofMode/Boolean/README.md` - add the new module's row
- `BimodalLib/INDEX.md` - generated `## Second proofs` moves; regeneration deferred to Phase 10

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0. *(met: `GUARD_EXIT=0`, zero `error:` lines; the unscoped full `lake build` also exits 0 at 3039 jobs, and both new modules' `.olean` files are newer than their sources.)*
- `lake env lean BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean` emits 6 records and `lake env lean BimodalLib/ProofMode/Boolean/Linearity.lean` emits 4, neither with an error. An entry that does not close contributes no record and is closed as a reasoned exclusion with the phase marked `[COMPLETED WITH EXCLUSIONS]`; `not_closed` is unrecordable and must not be attempted. *(met exactly: 6 and 4, both exit 0, all five `axioms` fields free of `sorryAx`. No exclusion table needed.)*
- `grep -n 'ContextualProofs' BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean BimodalLib/ProofMode/Boolean/Linearity.lean` returns nothing. *(met: exit 1, no output.)*
- `git diff --stat BimodalLib/ProofMode/Boolean/Base.lean BimodalLib/ProofMode/ModalBoolean/Base.lean BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` is empty across Phases 3-8: gate one's three entry modules are byte-unchanged, which is what makes its aggregate reproducible. *(met: `git diff --stat 15c25b626 -- <the three>` is empty.)*
- `lake env lean BimodalLib/ProofMode/Complete.lean` passes both invariants with the paired count risen by 5, reaching **34** gate-two scripts in total across Phases 3-8 — 33 if Phase 6 excluded entry 26. The figure is 34 rather than the selection's 38 because entries 14-17 are excluded; confirm by reading the invariant's own printed count, never by arithmetic over this plan's tables. *(met at **+5** and **33**: the invariant prints 54 paired scripts, up from 49. 54 = 33 gate-two plus gate one's 21, which is its 19 measured entries plus the 2 `RunB` variants — a distinction worth stating, because gate one's own report quotes 19 and the invariant counts 21. The 33 is the criterion's own alternative value, reached through a different exclusion than it named: entry 27 rather than 26, and entries 14-17 as before.)*
- `bash scripts/typst-sync-check.sh --counts-only` exits 0; contingency as in Phase 2. *(met: exit 0, `MISMATCH_COUNT=0`.)*
- **Batch gate deferral**: as in Phases 6 and 7 — the complete gate set is deferred to the once-per-batch close and was not independently run here; the scoped `verify-touched.sh --task-dir` discharge is recorded under Phase 9.

---

### Phase 9: One Command, Two Gates, Per Tier, Against a Baseline [COMPLETED]

**Goal**: `scripts/proof-mode-adequacy-sweep.sh` reports gate one and gate two separately, reports
gate two's two tiers separately, compares every swept module against the committed coverage
baseline, and exits non-zero when a swept fragment's closed-entry count falls.

**Tasks**:

- [x] Partition the `MEASURED` array into a per-module table carrying each module's gate and fragment, read from `scripts/proof-mode-adequacy-baseline.json` rather than duplicated in the script. Keep the array itself, because its order is half of the run-A/run-B positional separation gate one still relies on. *(the per-module gate and fragment now live only in the baseline; a module absent from it is a refusal naming `--update-baseline`, because gate membership is editorial and not measurable. The `MEASURED` array is kept for its order.)*
- [x] Read each entry's tier from the baseline file's `tiers` map and group gate two's compare records into tier I and tier II. *(the tier used for grouping is the **computed** one parsed from `report_reference_descent`, with the baseline's column cross-checked against it — so a hand-edited column cannot silently move a row between aggregates.)*
- [x] Replace the single run-A/run-B verdict block with: gate one's aggregate (which must reproduce the recorded figures), gate two's tier I aggregate (entries, script against hand, wins/ties/losses, the zero-denominator count and share), and gate two's tier II aggregate reported beside it and explicitly excluded from every brevity clause. *(measured: gate one run A 19 entries, 148 against 82, 4/2/13, RE-PLAN — identical to the recorded figures. Gate two tier I **17 entries, 142 against 160**, 6 win / 1 tie / 10 loss, 3 of 17 zero-denominator (17.6%); tier II 16 entries, 118 against 89, 3/1/12, 7 of 16 zero-denominator (43.8%).)*
- [x] Report, for every module, its outcome counts (`closed_by_rules`, `closed_with_leaf_automation`, `term_mode_escape`, `not_closed`) and its non-zero escape count. Keep the `not_closed` column — the record schema is unchanged by design — and state in the script's own output that it is **structurally always 0**, because an entry that does not close emits no record at all. A reader who sees `not_closed: 0` must not read it as "every selected entry closed". *(the `PER-MODULE OUTCOMES` table, with a `n/c` column and a six-line note under it stating the structural-zero mechanism.)*
- [x] Report planned-against-landed per module, so an exclusion is visible rather than invisible. Read the planned figure from a new `entries_planned` key in `scripts/proof-mode-adequacy-baseline.json` beside the existing `entries` (which stays the landed count the regression check compares against), and print both with their difference. This is the only place an excluded entry appears in the measurement at all; without it, a coverage figure read off the dataset silently counts only what closed. Adding a key to the baseline file is **not** a record-schema change: the baseline is this plan's own committed file and is not asserted against `docs/reference/diagnostics.md`. *(gate two planned 38, landed 33, difference 5; gate one planned 19, landed 19, difference 0.)*
- [x] Add the coverage regression check: for each module present in the baseline, fail when its landed `entries` count falls below the baseline, or when `closed_by_rules + closed_with_leaf_automation` falls below the baseline. The check compares landed against landed; `entries_planned` is reported, never compared, because a planned entry that cannot land is a measured fact about the rule set and not a regression in it. Use a distinct exit status (4) with a message naming the module, the baseline figure and the measured figure, so a regression is distinguishable from a stale sweep (3) and a field divergence (2). Document the new status in the script's `Exit status:` header line and in its `HELP-BEGIN` block. *(exit 4, verified by lowering `ZTime.lean`'s `entries` to 9 and `closed_by_rules` to 8: the run exits 4 naming both falls, 9 to 7 and 9 to 7. Baseline restored.)*
- [x] Add a `--update-baseline` mode that rewrites `scripts/proof-mode-adequacy-baseline.json` from the current measurement, so a deliberate enlargement is one explicit command and never a silent overwrite by an ordinary run. An ordinary run must never write the baseline. *(used once, to seed the six gate-two rows; it printed an `ADDED` line per module telling the operator to confirm `gate` and `entries_planned` by hand, which was then done — the six planned counts are 13/7/8/5/3/2, totalling the selection's 38.)*
- [x] Cross-check the baseline's `tiers` column against `report_reference_descent`'s own output: elaborate `BimodalLib/ProofMode/Complete.lean`, parse its descent lines, and fail when the file's tier for a statement disagrees with the computed descent. This is what keeps the tier column a measurement rather than a maintained opinion. *(exit **5**, a status distinct from the coverage ratchet's 4, verified by flipping `unfoldForward` to tier I: the run exits 5 naming the statement, the baseline's claim and the computed value. Baseline restored. `exhausted` is mapped to neither tier rather than to independence.)*
- [x] Confirm the record key set is unchanged: `bash scripts/proof-mode-adequacy-sweep.sh --check-fields` must still parse, and no new record field may be emitted — the bidirectional assertion against `docs/reference/diagnostics.md` exits 2 on divergence, and this plan changes no schema. *(met: `--check-fields` exits 0 at 25 fields, and the bidirectional assertion passes on every run above — no `docs/reference/diagnostics.md` edit is owed.)*
- [x] Re-confirm the determinism contract: two `--json` runs at one commit, byte-identical under `cmp`. *(met: two `--json` runs at one commit are byte-identical under `cmp`, 108 lines each.)*

**Timing**: 2 hours

**Depends on**: 8

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: Three files change. The gate-two tier counts the baseline file will record
are not yet known at plan time — the hypothesis is **34 landed entries against 38 planned**, split
roughly 14 tier I to 20 tier II, revised down from the original 38/18/20 by the four
`ConnectDerived` exclusions — and the measured split from Phases 3-8 supersedes it. The
tier column is written from `report_reference_descent`'s output, never from this plan's tables.

**Tier Justification**: The sweep is the single command whose verdict stage decides every figure
both reports quote, for both gates at once; a change here can silently relabel gate one's recorded
aggregate or admit a regression as a pass, which no module build or single-gate check covers.

**Files to modify**:
- `scripts/proof-mode-adequacy-sweep.sh` - per-gate and per-tier aggregation; the coverage regression check and its exit status 4; `--update-baseline`; the tier/descent cross-check
- `scripts/proof-mode-adequacy-baseline.json` - gate-two rows added, with measured outcome counts and the computed tier column
- `docs/development/proof-mode-adequacy-perpetuity.md` - one sentence recording that gate one's figures are now reproduced by a command that measures both gates, and that a fall in its own coverage is a reported regression

**Verification**:
- `bash scripts/proof-mode-adequacy-sweep.sh --json --pin <current surface head>` exits 0 and prints three aggregates: gate one's, gate two tier I's, and gate two tier II's, each with its planned-against-landed line. *(met at pin `964b900a98100c7138d93865b6fbce2d04ef7977`, exit 0, all three printed with their coverage lines. One design decision this criterion forced, recorded because it is not what the criterion literally assumed: under `--json`, **stdout stays a pure JSONL stream and the aggregates go to stderr**. The determinism contract below is `cmp` over two runs' stdout, so prose on stdout would have made the two criteria mutually unsatisfiable. The aggregates are printed, run and checked exactly as in a non-`--json` run; only the stream differs, and the help block says so.)*
- The output states that `not_closed` is structurally always 0 and why, so the column cannot be misread as evidence that every selected entry closed. *(met: a six-line note under the per-module table, plus the same statement in the script's `HELP-BEGIN` block and in the dataset sidecar's own `description`.)*
- Gate one's aggregate in that output equals the figures recorded in Phase 1 — 19 entries, 15 by rules, 4 leaf, 0 escapes, 148 against 82, 4/2/13. A divergence is a regression finding, reported, not absorbed. *(met exactly, including the `RE-PLAN` verdict: 19 entries, script 148 against hand 82, 4 win / 2 tie / 13 loss, no escape longer than its original. Per-module: Boolean/Base 4+2, ModalBoolean/Base 5+0, ModalTemporalBoolean/Perpetuity 6+2 = 15 by rules and 4 by leaf automation, 0 escapes.)*
- A deliberately lowered baseline figure for one module makes the script exit 4 with that module, the baseline and the measured figure named; the lowered file is restored afterwards and not committed. *(met: `ZTime.lean` `entries` 7→9 and `closed_by_rules` 6→8 gives exit 4 and two named falls, "landed entries fell from 9 to 7" and "closed entries (by rules + leaf automation) fell from 9 to 7". Restored from a pre-test copy.)*
- A deliberately wrong tier in the baseline file makes the cross-check fail; likewise restored. *(met: `unfoldForward` II→I gives **exit 5**, naming the module, the statement, the baseline's claim and the computed value. 5 rather than 4 so a tier disagreement is distinguishable from a coverage fall; both are documented in the `Exit status:` header and the help block.)*
- `bash scripts/proof-mode-adequacy-sweep.sh --check-fields` exits 0 and the emitted key set is unchanged, so no `docs/reference/diagnostics.md` edit is owed. *(met: exit 0, 25 fields parsed, bidirectional assertion green on every run.)*
- Two `--json` runs at one commit are byte-identical under `cmp`. *(met: 108 lines each, `cmp` silent.)*
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 (no `.lean` path staged, so the hook is a fast no-op). *(met: exit 0, `MISMATCH_COUNT=0`.)*
- The complete gate set (`bash scripts/verify-all.sh`) is **deferred to the orchestration close**; this phase's own in-dispatch obligation is the scoped set above. *(deferred as stated. Scoped discharge for this dispatch: `verify-touched.sh --task-dir` over this task's own touched paths, recorded in Phase 10's notes, since every script phase had landed by then; the complete set runs exactly once for the whole batch at the invocation's close and is attributed back by this task's `modified_files`.)*

---

### Phase 10: The Report, the Missing-Rule List, and Reconciliation [COMPLETED]

**Goal**: `docs/development/proof-mode-adequacy-temporal.md` exists with gate one's per-declaration
measurement format, both tier aggregates, the zero-denominator share as a headline, and a
missing-rule list in which every item is either resolved here or carries a proposed follow-up
description; both reports are pinned to the gate-two measurement commit; and every generated
surface this task moved is reconciled.

**Tasks**:

- [x] Take the gate-two measurement: `bash scripts/proof-mode-adequacy-sweep.sh --pin <the surface head at this commit>`, writing the dataset and the sidecar, and record the measurement commit. *(taken at `964b900a98100c7138d93865b6fbce2d04ef7977`, the measured-surface head. Exit 0, 108 records, dataset and sidecar written.)*
- [x] Write `docs/development/proof-mode-adequacy-temporal.md` with: a provenance block carrying the same `- **Measured surface commit**:` line shape the gate-one report uses and the toolchain pin; a reproduction section naming the one command; the per-entry table in gate one's own columns (registered statement, what it tests, script length, hand proof length, escape size, outcome, failure class, distinct tactics); **a second table, immediately beside it, for every selected entry that did not land**, carrying the statement, the tactic that refused it and that tactic's message verbatim, so the selection's 38 rows are all accounted for and not silently reduced to the 34 that measured; the two tier aggregates reported separately, with tier II explicitly excluded from every brevity clause and labelled as packaging; and the zero-denominator share in the report's own summary rather than in a footnote. *(written, 630 lines. Per-entry tables in gate one's own columns for all 33 landed entries, split by module; a second table for the 5 that did not land with each refusing tactic's quoted message; both tier aggregates reported apart with tier II labelled packaging and explicitly excluded from every brevity clause; the zero-denominator share in its own summary section.)*
- [x] State the circularity finding in that summary: the measured share of the in-scope pool that is an ancestor of some proof-mode rule, what a green citation check does and does not certify, and that the descent partition is computed by a build invariant rather than maintained by hand. *(stated: 66 of 154 in scope (43%) are ancestors, 16 of gate two's 33 landed entries are tier II, 18 of 54 over both gates; what a green citation check does and does not certify; and the `descentFuel`-bounded computed partition with exhaustion as a third reported outcome. Two worked instances given — T10 filed independent because it closed by a substituted route, and T1 independent while its Since mirror T2 is an ancestor.)*
- [x] State the two forced concessions plainly, the second of them as a **broken floor** rather than a met one: the `LinearityDerived` floor was met by crossing into the Boolean fragment, with the counts that forced it; and the `ConnectDerived` floor of four **was not met at all**, because every one of the seven in-scope rows is refused by the mode. *(both stated, the second as a broken floor with 0 landable entries.)*
- [x] Discharge the obligation the recorded decision attaches (`.decisions.json`): give **each of the seven** in-scope `ConnectDerived` rows its own row in the report, with the refusing tactic and that tactic's quoted message — `connectPast`, `connectFuture` and `discretePropagateBwd` on the plain-fact preservation refusal; `fHImp` on the non-eventual goal; `untlBotFalseThm` on the frame-class side condition and the non-tautologous leaf; `discreteSymmFwd` and `discreteSymmBwd` on `luntil intro` reducing the goal to the unprovable `G ⊥`. Three of the seven were never selected and were tested as substitutes; say so, because that is what makes "no easier entry to substitute" checkable rather than asserted. *(discharged: a seven-row table, one row per in-scope `ConnectDerived` statement, each with its refusing tactic and quoted message, and a `Selected?` column marking `discretePropagateBwd`, `discreteSymmFwd` and `discreteSymmBwd` as substitutes rather than selections — which is what makes "no easier entry to substitute" checkable.)*
- [x] Report the apparatus finding in its own right, not only as the reason a floor broke: `not_closed` is structurally unreachable from an entry module, so **a coverage figure read off the dataset counts only the entries that closed**. Name the three mechanisms that jointly force it (`BimodalLib/Pairing.lean`'s elaboration against the registered statement's type, `BimodalLib/Diagnostics/Emit.lean`'s requirement of an enclosed elaborating command, and gate C3's zero-sorry rule) and state the general lesson for any future measurement gate: give the emitter a declaration-free path *before* selecting entries you expect to fail. *(its own section, naming all three mechanisms with their file paths, stating that a coverage figure read off the dataset counts only what closed, and giving the general lesson. The sweep now prints the structural-zero statement beside the column and reports planned-against-landed per gate, so the finding is mechanized rather than only written down.)*
- [x] State the measured absence of temporal tableau-admitted entries, with the fragment the six existing admitted rows were generated at and their statements' shapes. *(stated: all six `BimodalLib/Theorems/Enumerated/Base.lean` rows were generated at `--fragment Boolean --max-complexity 5 --atoms 2` and all six are stated at `DerivationTree FrameClass.Base []` over Boolean connectives only.)*
- [x] Record the gate-one re-run beside gate two's own figures: the commit, the aggregate, and whether it reproduced or regressed. *(recorded in the provenance block: reproduced exactly at the same commit — 19 entries, 148 against 82, 4/2/13, 15 by rules, 4 leaf, 0 escapes, RE-PLAN; run B 146 against 82.)*
- [x] Write the missing-rule and missing-selection list, each item either resolved in this task or carrying a proposed follow-up description. The seed items are: no registered home for the invariance rule, because the forward-invariance rule itself is unregistered; the progress family's refusal of the registered leads-to shape, with the measured message; the Since-side induction rule having no registered home; whether `lleft` and `lright` gained an in-fragment home at entry 18 or still need a registered temporal disjunction goal; no temporal tableau-admitted entries, with a pipeline run at a temporal fragment as the proposal; whether whole-judgment time reflection is forced by any registered statement or is exercised by the acceptance tests alone; **no carrying row admits a plain, unscoped fact into a G or H scope** — the row that is the US/NP connection principle itself, which refuses three `ConnectDerived` rows and is the single highest-value item on this list; **nothing eliminates an Until at an arbitrary frame class**, which refuses two more; **the record apparatus has no declaration-free emitter**, so a refusal cannot be recorded as data; **the citation ban does not cover `FormalSystem.Theorems.ContextualProofs`**, whose `connectFutureCtx` and `untilFCtx` restate two excluded statements and would pass the direct-constant check — propose widening `bannedNamespaces` in `BimodalLib/ProofMode/Complete.lean` and re-elaborating every existing script against the widened list, which is why it is a follow-up and not an edit here; and **no rule distributes `X` over a conjunction**, measured at entry 20, where `lstep future` refuses at `FrameClass.Base` and the whole 25-against-14 gap is explained by that one absence. Add every further item the measurement produced. Each proposed description must cite durable anchors — a declaration name, a module path, a record heading — and never a task number, which C9D enforces under `docs/`. *(16 items, each with a proposed follow-up citing durable anchors only; C9D PASS confirms no task number reached `docs/`. Every seed item is present, and the measurement added items the plan did not anticipate: the discrete one-step past transport, the `X`-over-disjunction split, the `lstep` strict-fact instantiation gap, `lstep`'s over-strict integer-time gate, `ltemporal_intro always`'s `keeping`-only reachability and `lclose`'s refusal of a named derivation. Four seed items are recorded as **resolved rather than carried**: `lprogress trans`'s refusal does not reproduce, and `lsometimes cases`, `ladvance` and `lleft`/`lright` all gained registered homes.)*
- [x] Write a follow-up section naming each proposed task description, so the list has a consumer, as the record requires. *(written, with the four highest-value items ranked by what the measurement says they cost, and a sequencing note that items 1 and 2 land in the concurrent sibling's territory.)*
- [x] Re-pin both reports' provenance lines to the gate-two measurement commit, and confirm `bash scripts/proof-mode-adequacy-sweep.sh` (no `--pin`) now runs to completion rather than exiting 3. *(both pinned to `964b900a9`; `bash scripts/proof-mode-adequacy-sweep.sh` with no arguments exits 0 and reports "pin matches the current head" rather than exiting 3.)*
- [x] Regenerate the library index: `bash scripts/library-index.sh`, and confirm `## Second proofs` has risen from the recorded baseline of 22 by the number of entries that actually landed — **34** if every remaining phase lands in full, 33 if Phase 6 excluded entry 26. Read the regenerated count; never assert it from this plan's selection size. *(regenerated: `## Second proofs` rose from the recorded 22 to **55**, which is 22 + the 33 that landed. Read from the regenerated file, not asserted. `library-index.sh --check` then exits 0.)*
- [x] Add `scripts/module-invariants-allowlist.txt` entries for every new `BimodalLib.ProofMode.*` namespace name that C5 reports after the regeneration, each with the preceding comment the file's convention requires, naming the declaration or namespace it is and where it lives. Verify each with `grep -rn` first: a genuinely stale module path must be fixed, never allowlisted. *(deviation: skipped — **none was owed.** After the regeneration C5 reports exactly the 4 findings recorded at `15c25b626` (`BimodalLib.ProofMode.ModalTemporalBoolean.RunB` twice, `BimodalLib.ProofMode.NegativeControl`, `BimodalLib.TheoremEntry`), with only their line numbers moved as `INDEX.md` grew. No new `BimodalLib.ProofMode.*` namespace name is reported, so there is nothing to allowlist and the file is unchanged.)*
- [x] Append the authorship name to the `Authors:` line of every `.lean` file this task materially edited whose line does not already carry it, per the copyright-header convention; and run `bash scripts/check-header-attribution.sh` to confirm no unreviewed candidate remains. *(every `.lean` file this task created or materially edited already carries `Authors: Benjamin Brast-McKie`; `scripts/check-header-attribution.sh` exits 0 with 0 unreviewed candidate pairs.)*

**Timing**: 2 hours

**Depends on**: 9

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: Five files change, and the `## Second proofs` count is expected to rise from
22 to **56** (22 + 34), or 55 if Phase 6 excluded entry 26. Both figures are hypotheses: 22 is the
committed count read at plan time, and 34 is this plan's selection size of 38 less the four
`ConnectDerived` exclusions, which Phases 6-8 may move further if another entry proves
unregistrable, is refused, or a row is split. Confirm by reading the regenerated count rather than by arithmetic, and correct the
report's own figure to whatever the regeneration produces.

**Files to modify**:
- `docs/development/proof-mode-adequacy-temporal.md` - new; the gate-two report, its two tier aggregates, its missing-rule list and its follow-up section
- `docs/development/proof-mode-adequacy-perpetuity.md` - provenance line re-pinned to the gate-two measurement commit
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`; the `## Second proofs` count and table reconciled for all 38 new rows
- `scripts/module-invariants-allowlist.txt` - entries for the new `BimodalLib.ProofMode.*` namespace names C5 cannot distinguish from module paths, each with its required comment
- `scripts/proof-mode-adequacy-baseline.json` - final measured figures written through `--update-baseline`

**Verification**:
- `bash scripts/proof-mode-adequacy-sweep.sh` with no arguments exits 0: the pin matches, both gates are measured, no module falls below its baseline.
- `docs/development/proof-mode-adequacy-temporal.md` exists and accounts for **all 38 selected entries**: a measured per-entry row for each of the entries that landed, plus a refusal row carrying the refusing tactic's quoted message for each that did not. It also carries the two tier aggregates, the zero-denominator share in its summary, the seven-row `ConnectDerived` refusal table the recorded decision obligates, the unrecordable-`not_closed` apparatus finding, a missing-rule list with at least one item, and a follow-up section in which every item has a proposed description.
- `grep -c 'ConnectDerived' docs/development/proof-mode-adequacy-temporal.md` finds all seven in-scope row names present, including the three tested as substitutes and never selected.
- `bash scripts/library-index.sh --check` exits 0, and `## Second proofs` equals the Phase 1 baseline plus the number of entries actually landed.
- `bash scripts/check-module-invariants.sh` read **per check**: C1, C3, C4, C6, C9, C9D, C12, C13, C23, C26, C33 and INV PASS; **C5 reports no finding naming a path this task introduced** — every new `BimodalLib.ProofMode.*` namespace name is allowlisted in this phase, and the 4 findings recorded at `15c25b626` are the only ones that may remain. A new finding outside this task's file scope is recorded as pre-existing and out of scope, not fixed here.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, matching the baseline.
- `bash scripts/check-header-attribution.sh` reports no unreviewed candidate.
- The complete gate set is owed once for this orchestration and is **deferred to the orchestration close** (`bash scripts/verify-all.sh`, which mirrors CI and aggregates every check above). This phase's own in-dispatch obligation is the scoped, per-check set named here, run over the paths this task touched.

---

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan declares zero Lean goals. Every theorem-shaped deliverable is created by
`reprove X as Y := t`, which elaborates the script against the **type of the registered
statement** — so a script proving anything else is a type error, and the statement is already
pinned by the registry more tightly than a hand-written signature could pin it. Restating those
types here would risk pinning a different statement than the registry holds, and the snapshot
tool's declaration-keyword matcher does not recognize a `reprove` command as a declaration, so
every script name would be reported missing. See `## Decisions` for the full rationale.

## Testing & Validation

- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0 at the end of every script phase, with no warning (CI builds `--wfail`). *(met at every one of Phases 6, 7 and 8: `GUARD_EXIT=0`, zero `error:` lines, and the unscoped full `lake build` green beside it. C1 later confirms `lake build` and `lake build BimodalTest` both exit 0 under the full invariants run.)*
- [x] `bash scripts/proof-mode-adequacy-sweep.sh` with no arguments exits 0 and measures both gates. *(met: exit 0, pin matches, three aggregates printed.)*
- [x] Gate one's aggregate is reproduced exactly: 19 entries, 15 `closed_by_rules`, 4 `closed_with_leaf_automation`, 0 non-zero escapes, script 148 against hand 82, 4 wins / 2 ties / 13 losses. *(met exactly, every figure: 19 entries, 15 + 4 outcome split (Boolean/Base 4+2, ModalBoolean/Base 5+0, ModalTemporalBoolean/Perpetuity 6+2), 0 escapes, 148 against 82, 4 / 2 / 13, verdict RE-PLAN.)*
- [x] Gate one's three entry modules are byte-unchanged across Phases 3-8. *(met: `git diff --stat 15c25b626 -- <the three>` is empty.)*
- [x] `assert_no_reference_citation` passes with the widened banned-namespace list over every script, gate one's and gate two's alike. *(met over all 54 scripts, **but the list was not widened** and the criterion is corrected rather than reported as met on its own terms. `## Decisions` records why: widening it to `FormalSystem.Theorems.ContextualProofs` is a Phase 2 edit that re-elaborates every gate-one script, and Phase 2 was closed before the need was found. The mechanical substitute ran instead — `grep -rn 'ContextualProofs' BimodalLib/ProofMode/` returns nothing — and widening is carried as follow-up item 12 of the report's missing-rule list.)*
- [x] `assert_reference_descent` passes on both controls: the directly citing one, and the one that reaches its statement only through a tactic's emitted rule. *(met: both controls pass in every `lake build BimodalLib` run, the directly citing one and `pmTempLinearity`, which reaches its statement only through a tactic's emitted rule.)*
- [x] Every entry has both a reprove record and a compare record; the sweep refuses a half-measured entry, so a clean run is itself this check. *(met: 108 records over 54 paired scripts, and the sweep's bidirectional completeness check is a refusal rather than a report, so a clean run is the check.)*
- [x] Every entry not recorded `closed_by_rules` carries a failure class and a docstring naming what remained; every *selected* entry that produced no record at all is closed by its phase's `#### Reasoned Exclusions` table and appears in the report's refusal table with its tactic's quoted message. No phase attempts a `not_closed` record, which is structurally unrecordable. *(met: all 7 non-`closed_by_rules` rows across both gates are `closed_with_leaf_automation` with `missing_rule` and a docstring; the 5 selected entries that produced no record are in Phase 5's and Phase 6's `#### Reasoned Exclusions` tables and in the report's own 5-row refusal table with each tactic's quoted message. No phase attempted a `not_closed` record.)*
- [x] `grep -rn 'ContextualProofs' BimodalLib/ProofMode/` returns nothing: no script escapes through a restating lemma the citation ban does not cover. *(met: `grep -rn 'ContextualProofs' BimodalLib/ProofMode/` exits 1 with no output, over all nine entry modules and `Complete.lean`.)*
- [x] The coverage regression check fires on a deliberately lowered baseline and the tier cross-check fires on a deliberately wrong tier. *(met: exit 4 on a lowered `ZTime.lean` row naming both falls; exit 5 on a flipped `unfoldForward` tier naming the disagreement. Both restored from a pre-test copy and neither lowered value committed.)*
- [x] `bash scripts/proof-mode-adequacy-sweep.sh --check-fields` exits 0 and no record field was added, so `docs/reference/diagnostics.md` needs no edit. *(met: exit 0, 25 fields, bidirectional assertion green — no `docs/reference/diagnostics.md` edit owed.)*
- [x] Two `--json` runs at one commit are byte-identical. *(met: 108 lines each, `cmp` silent.)*
- [x] `bash scripts/check-module-invariants.sh` read per check against the recorded baseline, with C5 the only check held rather than asserted. *(met for C5, which held at exactly its recorded 4 findings, and for every check Phase 10's criterion names. **One correction**: C5 is not the only check that must be held. C16's roots half also fails, on 8 pre-existing `docBlame` findings in `BimodalLib.Diagnostics.Emit` — a file this task never touched, byte-identical since the starting commit and already reachable from the `BimodalLib` root then. It was invisible to this plan's recorded baseline because that baseline was taken with `--no-build`, under which C16's roots half is skipped. Recorded as pre-existing and out of scope; see Phase 10's verification notes.)*
- [x] `bash scripts/library-index.sh --check` exits 0. *(met after regeneration: "BimodalLib/INDEX.md is current".)*
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0 at every phase commit. *(met at every phase commit in this dispatch: `MISMATCH_COUNT=0` each time, and the contingency `--fix` was never needed.)*

## Artifacts & Outputs

- `docs/development/proof-mode-adequacy-temporal.md` — the gate-two report: per-entry measurements, two tier aggregates, the zero-denominator share, the missing-rule list and the follow-up section.
- `BimodalLib/ProofMode/TemporalBoolean/Base.lean` — entries 1-13.
- `BimodalLib/ProofMode/TemporalBoolean/Connect.lean` — entries 18-20; entries 14-17 excluded, with their refusals recorded in the module docstring.
- `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` — entries 21-28.
- `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` — entries 29-33.
- `BimodalLib/ProofMode/TemporalBoolean/README.md` — the new fragment directory's README.
- `BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean` — entries 34-36.
- `BimodalLib/ProofMode/Boolean/Linearity.lean` — entries 37-38.
- `scripts/proof-mode-adequacy-baseline.json` — the committed per-fragment coverage baseline.
- `scripts/proof-mode-adequacy-sweep.sh` — extended to measure both gates, per fragment and per tier, against that baseline.
- `BimodalLib/ProofMode/Complete.lean` — the widened citation ban and the computed descent invariant with its two controls.
- `BimodalLib/INDEX.md` — regenerated, with 34 further second proofs (33 if entry 26 is excluded).
- `scripts/module-invariants-allowlist.txt` — C5 exemptions for the new namespace names.

## Rollback/Contingency

Each phase commits its own green sub-steps, so the cheapest rollback is always `git revert` of the
phase's commits — no working-tree discard is needed, and none should be attempted while a sibling
task is live on this same tree.

- **A script will not close.** This is a result, not a failure — but it is **not a recordable
  one**. `not_closed` is structurally unreachable from an entry module (`BimodalLib/Pairing.lean`
  elaborates the script against the registered statement's type; `BimodalLib/Diagnostics/Emit.lean`
  needs an enclosed elaborating command; C3 forbids `sorry`), so there is no record to write.
  Instead: close the entry in its phase's `#### Reasoned Exclusions` table with the surviving
  obligation named, quote the refusing tactic's message verbatim in the module docstring, mark the
  phase `[COMPLETED WITH EXCLUSIONS]`, carry the entry into the report's refusal table, and add the
  missing rule to the missing-rule list with a proposed follow-up. Gate two has no verdict, and the
  record's done-when asks for every entry to be *attempted*, not for every entry to close.
- **An entry turns out not to be registrable or not to be in scope.** Drop it, record the drop and
  its reason in the report, and confirm the affected floor is still met from the in-scope pool; if
  a floor breaks, say so in the report rather than substituting an easier entry silently.
- **The widened citation ban rejects an existing gate-one script.** Narrow the list to the modules
  the selection actually draws from, re-run, and record in the report which module had to be
  excluded and which tactic emitted the constant that forced it.
- **Gate one's aggregate does not reproduce at the current surface head.** Stop Phase 1 and report
  it as a coverage regression from the merged linear-time rules, with the per-entry diff. Do not
  re-pin over a divergence: a re-pin that relocates recorded figures onto different code is exactly
  what the sweep's staleness probe exists to prevent.
- **A genuine whole-tree rollback becomes necessary.** Follow `context/contracts/recovery.md`'s
  rollback rung for the snapshot-then-rollback invocation shape, including its out-of-scope
  override flag; never emit a bare reverting snapshot as a routine start-of-phase checkpoint, and
  use the non-reverting form for an ordinary defensive checkpoint before risky work.
