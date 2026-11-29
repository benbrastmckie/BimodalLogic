# Research Report: Task #948

**Task**: 948 - proof_mode_reprove_temporal_slice
**Started**: 2026-11-29T19:13:00Z
**Completed**: 2026-11-29T20:05:00Z
**Effort**: ~1 session, research only
**Dependencies**: 947 (`proof_mode_reprove_perpetuity`, completed), 949 (`proof_mode_linearity_case_tactic`, completed), 950 (`proof_mode_until_since_intro_unfold_induction`, completed), 972 (`theorem_library_tableau_pipeline`, completed)
**Sources/Inputs**:
- Codebase: `records/proof-mode.md` (M4, M5, Gates), `records/theorem-library.md` (`## Evaluating the proof mode`, `## Diagnostics`), `docs/development/proof-mode-adequacy-perpetuity.md`, `scripts/proof-mode-adequacy-sweep.sh`, `BimodalLib/ProofMode/`, `BimodalLib/Theorems/`, `FormalSystem/Automation/ProofMode/`, `FormalSystem/Theorems/ProofMode/`
- Compiled probes under `lake env lean` (15 proof-mode scripts, one rule-descent closure, one gate-one re-run)
- lean-lsp MCP: not used; every measurement below is a compiled probe or a script run, which is the stronger evidence tier
**Artifacts**: - `specs/948_proof_mode_reprove_temporal_slice/reports/01_gate-two-temporal-sweep-selection.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The gate-one sweep is stale today and will not run.** `scripts/proof-mode-adequacy-sweep.sh`
  exits 3 (`STALE SWEEP`, "Nothing was measured"): the report pins measured-surface commit
  `e7a93a7f` while the surface head is `f6076a096`, moved by 11 commits from the two M4 records.
  Re-running it with `--pin f6076a096` reproduces gate one **exactly** — 19 entries, 15
  `closed_by_rules`, 4 `closed_with_leaf_automation`, 0 escapes, script 148 against hand 82, 4
  wins / 2 ties / 13 losses. So there is **no coverage regression from the M4 merge**, and a
  re-pin is the entire repair.
- **43% of gate two's candidate pool is circular.** 66 of the 154 registered entries in scope
  (`TemporalBoolean` at Base and ZTime, `ModalTemporalBoolean` at Base) are **ancestors of some
  proof-mode rule**: the rule a script would invoke descends from the registered statement the
  script is a second proof of. `assert_no_reference_citation` passes them anyway, because it reads
  direct constants only. Every natural home for an M4 rule is in this class. This is the single
  most important finding and it must change how the selection is read, not merely how it is fixed.
- **The length comparison is near-empty on this pool.** 98 of the 154 in-scope entries (64%) have
  a reference proof with no tactic block at all, so `hand_proof_length` is 0 and the entry is an
  automatic loss whatever the script does. Gate one had 3 such rows in 19 (16%).
- **The mandated per-file floors cannot all be met inside the stated scope.** Only **three**
  `LinearityDerived.lean` rows are registered in scope, against a floor of four; `ConnectDerived.lean`
  has seven, of which exactly **one** has a tactic reference proof.
- **No tableau-admitted entry is in scope.** All six `BimodalLib.Theorems.Enumerated` rows were
  generated with `--fragment Boolean`; their statements are `A→(B→A)`, `□⊥→A`, `□A→A`, `□(□⊥→A)`,
  `□(□A→A)`, `A→□(□(A→⊥)→⊥)`. Not one temporal operator among them.
- **The rules themselves work.** 15 scripts were written and elaborated: 12 closed by the mode's
  rules alone on the first attempt, 1 closed with leaf automation (needing `noncomputable reprove`),
  2 did not close. Two large measured wins: `unfoldForward` **7 against 38** and `z1Schema`
  **6 against 29**.
- **Recommended shape**: a two-tier selection (independent / packaging) with the partition computed
  by a build invariant rather than asserted, a widened `bannedNamespace` list (measured safe), one
  extended sweep command with a committed coverage baseline, and length reported on tier I only.

## Context & Scope

Gate two (M5) measures the temporal rule set M4 provides against the library and lists what the
set lacks. Per `records/proof-mode.md`, gate two **has no verdict as filed**: its output is a
measured report plus a missing-rule list, each item either added here or named with a proposed
follow-up. Per `records/theorem-library.md`'s `## Evaluating the proof mode`, a sweep fixes a
selection of registered entries *chosen for what it tests*, writes one script per entry in
`BimodalLib/ProofMode/` against the registered statement without citing the reference proof,
produces one record per entry, and is re-runnable by one command.

The revised description fixes: scope = entries registered from `TemporalBoolean` and the rest of
`ModalTemporalBoolean`, at Base and at ZTime; location = `BimodalLib/ProofMode/<Fragment>/`, with
nothing under `FormalSystem/Examples/`; floors = at least four entries registered from each of
`TemporalDerived.lean`, `ConnectDerived.lean` and `LinearityDerived.lean`, `tempLinearity` among
them, a US or UF proof, a Since-side mirror; the first gate's sweep re-runs with gate two's and a
fall in coverage is a regression.

Research was scoped to what a plan cannot safely guess: the candidate pool's real shape, whether
each M4 rule has a home, whether the no-citation check means what it appears to mean here, and
whether the one-command re-run is reachable. Gate one's own meta-finding made attempted scripts
mandatory rather than optional — it recorded that every rule home there had been assigned from the
shape of a rule's name against the shape of an entry, and that seven of the guesses were wrong.
So every claim below about a rule having a home is a compiled script, not a reading.

## Findings

### Codebase Patterns

#### 1. The candidate pool, inventoried

The three in-scope registries hold **154** `register_theorem` rows: 109 at
`BimodalLib/Theorems/TemporalBoolean/Base.lean`, 16 at `.../TemporalBoolean/ZTime.lean`, 29 at
`.../ModalTemporalBoolean/Base.lean`. Each row's declaring module was resolved and its reference
proof's body scanned for a tactic block with comments and docstrings stripped first.

| Partition | Entries |
|---|--:|
| Reference proof has at least one tactic block | **56** |
| Reference proof is a term — `hand_proof_length` will be 0 | **98** |

By declaring module, with the three mandated floors first:

| Declaring module | In scope | With a tactic reference proof |
|---|--:|--:|
| `TemporalDerived.lean` | 67 | 14 |
| `ConnectDerived.lean` | **7** | **1** (`connectPast`) |
| `LinearityDerived.lean` | **3** | **1** (`tempLinearityPast`) |
| `DiscreteUnfolding.lean` | 22 | 12 |
| `Interaction.lean` | 16 | 1 |
| `Perpetuity/MonotonicityDuality.lean` | 11 | 11 |
| `Perpetuity/Principles.lean` | 11 | 9 |
| `DedekindDerived.lean` | 6 | 0 |
| `Combinators.lean`, `ModalDerived.lean` | 3, 3 | 1, 2 |
| `Perpetuity/Helpers.lean`, `Propositional/Core.lean`, `GeneralizedNecessitation.lean` | 2, 2, 1 | 2, 1, 1 |

Two consequences for the floors:

- **`LinearityDerived.lean` cannot supply four in-scope entries.** The registered rows are
  `tempLinearity`, `tempLinearityLegacy` and `tempLinearityPast` at `TemporalBoolean/Base`. The
  only other registered `LinearityDerived` rows are `density` (at `Dense`, outside the stated
  frame classes) and `claviusThm`, `orInlThm`, `orInrThm` (at `Boolean/Base`, outside the stated
  fragments). The module's remaining declarations are `orElimThm` (Boolean), and
  `tempLinearityLegacyAt` / `tempLinearityPastAt`, which are context-lifted (`Γ ⊢[fc] …`) and so
  are not closed registrable statements.
- **`ConnectDerived.lean`'s floor forces three zero-denominator rows.** Of its seven in-scope rows
  only `connectPast` has a tactic body; `connectFuture`, `discretePropagateBwd`, `discreteSymmBwd`,
  `discreteSymmFwd`, `fHImp` and `untlBotFalseThm` are terms.

#### 2. Rule descent: 66 of 154 entries are circular second proofs

The union transitive closure of the values of all **198** declarations under
`FormalSystem.Theorems.ProofMode` was computed (closure size 1221 constants, fixpoint reached with
fuel to spare) and the 154 in-scope entries tested for membership.

| | Tactic reference proof | Term reference proof | Total |
|---|--:|--:|--:|
| **Ancestor of a proof-mode rule** | 24 | 42 | **66** |
| **Independent** | 32 | 56 | **88** |

Per-rule descent, measured:

| Registered statement | Proof-mode rules descending from it |
|---|--:|
| `DiscreteUnfolding.unfoldForward` | **15** (incl. `untilExpandCases`, `untilInductionRule`, `forwardInvariant`, `pastInvariantRule`) |
| `DiscreteUnfolding.untilExpandRule` | 10 (incl. `untilExpandCases`, `untilInduction`) |
| `DiscreteUnfolding.untilContractRule`, `unfoldBackward` | 2 each (`untilContract`, `sinceContract`) |
| `DiscreteUnfolding.z1Schema` | 2 (`futureBackwardInduction`, `pastBackwardInduction`) |
| `LinearityDerived.tempLinearity` | 2 (`futureLinearityCases`, `pastLinearityCases`) |
| `LinearityDerived.tempLinearityLegacy` | 1 (`futureLinearityCases`) |
| `LinearityDerived.tempLinearityPast` | 1 (`pastLinearityCases`) |
| `TemporalDerived.untilIntroRule` | 2 (`untilIntro`, `sinceIntro`) |
| `TemporalDerived.sinceIntroRule` | 1 (`sinceIntro`) |

`FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` says so in its own header: it imports
`FormalSystem.Theorems.LinearityDerived` and builds `futureLinearityCases` from
`tempLinearityLegacyAt`, `pastLinearityCases` from `tempLinearityPastAt`, and the Until/Since
shapes from `Axiom.linear_until`. The M4 rule set was built by lifting library theorems into
tactic-shaped rules, so re-proving those theorems through those rules is circular.

Every natural rule home in the registered pool is in the ancestor class. Measured, one row per
rule family:

| Rule the entry would exercise | Natural registered home | Class |
|---|---|---|
| `llinearity cases` future / past | `tempLinearity`, `tempLinearityLegacy`, `tempLinearityPast` | ancestor |
| `llinearity cases` untl / snce | `DerivedAxioms.linearUntilLegacy`, `DerivedAxioms.linearSince` | ancestor |
| `luntil intro`, `lsince intro` | `untilIntroRule`, `sinceIntroRule` | ancestor |
| `luntil contract`, `lsince contract` | `untilContractRule`, `sinceContractRule` | ancestor |
| `luntil expand`, `lsince expand` | `untilExpandRule`, `sinceExpandRule`, `unfoldForward` | ancestor |
| `linduction future` / `past` | `z1Schema`, `z1EventBot`, `nextAllFuture` | ancestor |
| `lstep future` / `past` | `nextOfAllFutureRule`, `prevOfAllPastRule`, `succIndicatorAt` | ancestor |
| `lprogress` family | `leadsToTransRule`, `leadsToConsequenceRule`, and the two past mirrors | ancestor |
| `lsometimes` family | `futureToSometimes`, `presentToSometimes`, `sometimesToOr` | ancestor |

The independent, tactic-bodied rows — the 32 on which a length comparison is both honest and
informative — are dominated by **consequences** rather than rule sources. The largest:
`Perpetuity.persistence` (53 source lines), `Perpetuity.alwaysDne` and `alwaysDni` (32 each),
`Perpetuity.futureKDist` (25), `DiscreteUnfolding.unfoldTableBackward` (23),
`unfoldTableForward` (21), `noBlockingTriple` (20), `dfSchema` (19), `TemporalDerived.orToSometimes`
(15), `pastKDistFromFuture` (11), `ConnectDerived.connectPast` (6), `TemporalDerived.pastCollapse` (5).

All **ten Perpetuity supporting lemmas filed at `TemporalBoolean`** — which gate one's report
named explicitly as "gate two's inheritance" — fall in this class: `alwaysDne`, `alwaysDni`,
`alwaysToFuture`, `alwaysToPast`, `alwaysToPresent`, `futureKDist`, `pastKDistFromFuture`,
`pastPresentFutureToAlways`, `temporalDualityNeg`, `temporalDualityNegRev`. All ten are
independent and all ten have tactic reference proofs.

#### 3. What the no-citation check does and does not certify

`BimodalLib/ProofMode/Complete.lean`'s `reproofCitationViolations` reads
`Lean.Expr.getUsedConstants` on the script's own value — **direct constants only, not the
transitive closure** — and rejects the script's paired statement plus anything under
`bannedNamespace`, a single `Name` currently fixed at `FormalSystem.Theorems.Perpetuity`. Gate one
chose the narrow ban deliberately, because the mode's tactics emit their own proved rules into a
script's value and a wide ban would reject honest scripts for what their tactics emit.

Measured on the probed scripts, the constants a script's value actually carries from
`FormalSystem.Theorems` outside `…ProofMode` are only `Propositional.orIntroL` and
`Propositional.orIntroR`, emitted by `lleft` / `lright`. Nothing else, in any probe. In
particular **no script cited its own paired statement**, and no script cited any
`LinearityDerived`, `DiscreteUnfolding`, `TemporalDerived` or `ConnectDerived` declaration
directly — including the scripts for `unfoldForward` and `z1Schema`, whose tactics' rules descend
from exactly those statements.

So the check is sound as written and silent about descent. A green
`assert_no_reference_citation` certifies *the author cited nothing*; it does not certify *the
derivation is independent of the reference proof*. For an ancestor entry the two differ, and on
this pool they differ for 43% of the candidates.

#### 4. The one-command re-run and the regression comparison

`scripts/proof-mode-adequacy-sweep.sh` hardcodes: a three-element `MEASURED` module array in
`BimodalLib/ProofMode/Complete.lean`'s import order (the array order is half of the run-A/run-B
positional separation, so it cannot be globbed); `DOC` = the gate-one report, from which the pin
is parsed; and a seven-element `SURFACE` whose members include `BimodalLib/ProofMode`,
`FormalSystem/Theorems/ProofMode` and `FormalSystem/Automation/ProofMode`.

Three mechanical consequences:

- **It exits 3 today.** Run verbatim: `STALE SWEEP`, pin `e7a93a7f…`, head `f6076a096…`,
  "Nothing was measured", exit 3. Adding a gate-two module under `BimodalLib/ProofMode/` moves the
  surface head again, so gate two cannot leave the pin alone.
- **Gate one reproduces at the new head.** `--json --pin f6076a096…` collected 42 records from the
  three modules and the probe, and run A aggregates to **19 entries, 15 `closed_by_rules`, 4
  `closed_with_leaf_automation`, 0 non-zero `escape_size`, script 148 against hand 82, 4 wins / 2
  ties / 13 losses** — identical to the recorded figures. No regression from the M4 merge.
- **There is no committed dataset to diff against.** `/data` is gitignored (`.gitignore:112`), so
  `data/proof-mode-adequacy-sweep.jsonl` is regenerated and never committed. A regression check
  therefore needs a *committed* coverage baseline; the alternative, re-parsing prose tables out of
  the gate-one report, is fragile and makes the report its own baseline.

The record schema is further constrained: the sweep asserts the emitted key set against
`docs/reference/diagnostics.md` **in both directions** and exits 2 on divergence, so any new record
field obliges a documentation edit, and any documented-but-unemitted field fails too.

#### 5. Tableau-admitted entries: none in scope

`BimodalLib/Theorems/Enumerated/Base.lean` carries six `register_theorem` rows
(`enumerated0`…`enumerated5`), generated by `scripts/theorem-library-pipeline.sh --fragment
Boolean --max-complexity 5 --atoms 2`. Their statements are `(A → (B → A))`, `(□⊥ → A)`,
`(□A → A)`, `□(□⊥ → A)`, `□(□A → A)` and `(A → □(□(A → ⊥) → ⊥))`. None has a temporal operator, so
the description's clause "entries admitted by `theorem_library_tableau_pipeline` are included
where they exercise something the hand proofs do not" is satisfied by exclusion: there is nothing
in scope to include. Producing temporal admitted entries would mean a new pipeline run at
`--fragment TemporalBoolean`, which is library work and not gate two's.

#### 6. `noncomputable reprove` already exists

`BimodalLib/Pairing.lean`'s `reproveAs` syntax takes an optional `noncomputable` modifier, and
gate one already uses it for its four leaf-automation entries (`pmClassicalMerge`, `pmEm`,
`pmPerpetuity6`, `pmBridge1`, plus two run-B variants). The route `records/theorem-library.md`
requires for a leaf-automation outcome is in place; nothing is owed here.

### External Resources

No Mathlib search was needed: every question was about this repository's own rule set and
registry. `lean_leansearch`, `lean_loogle`, `lean_leanfinder` and `lean_state_search` were not
called, so no rate limit was touched and no search failure needs reporting. The evidence tier is
compiled probes under `lake env lean`, which is above an LSP lookup rather than below it.

### Recommendations

Each recommendation names the compiled gate that decides it, and the measured result. The gates in
play are `reprove`'s type check, `assert_no_reference_citation` /
`reproofCitationViolations`, and `scripts/proof-mode-adequacy-sweep.sh`.

1. **Fix the selection in two reported tiers: tier I independent, tier II packaging.** Tier I
   entries are not ancestors of any rule their script invokes; they carry the length comparison and
   the adequacy claim. Tier II entries are ancestors, included because they are the only homes for
   several M4 rules and the done-when requires the selection to exercise every rule M4 provides;
   their records count toward coverage, failure classes and tactic usage, and **never** toward
   brevity. Report the two aggregates separately, as gate one reports run A and run B.
   [VERIFIED: PASS — the partition is a measured closure over 198 ProofMode declarations against
   all 154 in-scope entries, run via `lake env lean` on a `run_cmd` probe; 66 ancestor / 88
   independent, cross-tabulated against proof shape above]

2. **Compute the tier partition as a build invariant, not as a column somebody maintains.** Add a
   command beside `assert_no_reference_citation` in `BimodalLib/ProofMode/Complete.lean` that, for
   each `ReproofEntry` row, takes the transitive closure of the script's value and reports whether
   the row's own paired statement appears in it. Make it reporting-only (it must not fail the
   build, since tier II rows are deliberate), with a negative control in the shape the existing
   check already uses. Prefer this to a new record field: the sweep asserts the record key set
   against `docs/reference/diagnostics.md` in both directions and exits 2 on divergence, so a new
   field is a schema change the description's "RECORDS … as in `proof_mode_reprove_perpetuity`"
   clause does not ask for.
   [VERIFIED: PASS — the same closure computation run as a `run_cmd` probe reproduced descent for
   all nine rule-source statements listed above; the bidirectional field-set assertion and its
   exit 2 were read in `scripts/proof-mode-adequacy-sweep.sh`]

3. **Widen `bannedNamespace` from one `Name` to a list covering the gate-two source modules**:
   `FormalSystem.Theorems.LinearityDerived`, `FormalSystem.Theorems.ConnectDerived`,
   `FormalSystem.Theorems.TemporalDerived`, `FormalSystem.Theorems.DiscreteUnfolding`,
   `FormalSystem.Theorems.Interaction`, `FormalSystem.Theorems.DedekindDerived`, keeping
   `FormalSystem.Theorems.Perpetuity`. Without it a `tempLinearityLegacy` script may cite
   `tempLinearity`, which restates it up to two disjunct rotations, and pass. Do **not** extend the
   ban to `FormalSystem.Theorems.Propositional`.
   [VERIFIED: PASS — `reproofCitationViolations`'s predicate was evaluated against every probed
   script's `getUsedConstants`: the only non-`ProofMode` `FormalSystem.Theorems` constants any
   script carries are `Propositional.orIntroL` / `orIntroR` from `lleft` / `lright`, so the widened
   list rejects no honest script, and a ban including `Propositional` would reject every
   disjunction script]

4. **Report length on tier I only, and report the zero-denominator share as a headline rather than
   a footnote.** 98 of 154 in-scope entries have `hand_proof_length` 0. Keep gate one's unit and
   its direct `script_length` against `hand_proof_length` comparison (never `length_ratio`, so a
   zero denominator counts as the loss it is), and state the share in the report's own summary.
   [VERIFIED: PASS — `#reprove_record` / `#compare_record` were run on eight candidate scripts and
   returned real figures, including four `length_ratio: null` rows with `hand_proof_length` 0;
   see the measured table below]

5. **Weight tier I toward the long unfactored tactic proofs, which is where the mode demonstrably
   wins.** The two measured wins are both of this shape, and gate one's structural finding predicts
   it: the mode wins where the library has not factored its own work. Concretely, prefer
   `unfoldTableForward`, `unfoldTableBackward`, `noBlockingTriple`, `dfSchema` (ZTime,
   `DiscreteUnfolding`, independent, 19–23 source lines each) and the ten Perpetuity supporting
   lemmas at `TemporalBoolean` that gate one assigned here, led by `alwaysDne`, `alwaysDni` and
   `futureKDist`.
   [VERIFIED: PASS — `unfoldForward` measured at script 7 against hand 38 (ratio 0.184) and
   `z1Schema` at 6 against 29 (0.206) under `#compare_record`; both closed `closed_by_rules` with
   `escape_size` 0]

6. **Meet the `LinearityDerived` floor with `orInlThm` and `orInrThm` from `Boolean/Base`, and say
   in the report that the floor forced a fragment crossing.** This is the cheapest resolution of
   the conflict and it pays a second debt: gate one's missing-rule item 2 recorded that `lleft` /
   `lright` have no home because "no rule is missing; the *selection* is. Gate two needs a
   constructively provable disjunction goal." `orInlThm : A → (A ∨ B)` and
   `orInrThm : B → (A ∨ B)` are exactly that. The alternative, `density` at `Dense`, is worse: it
   crosses the frame-class clause instead, and dense-time rules belong to a record that is still in
   research.
   [VERIFIED: PASS — `lleft` and `lright` closed six probed scripts (`untilExpandRule`,
   `unfoldForward`, `tempLinearity`, `tempLinearityPast`, `tempLinearityLegacy`,
   `linearUntilLegacy`), so the tactics work against a disjunction goal; the three-row registration
   count was read directly from `BimodalLib/Theorems/Boolean/Base.lean:47-49`]

7. **Extend the existing sweep script rather than adding a second command, and re-pin it in the
   same phase.** Append the gate-two modules to `MEASURED` in `Complete.lean` import order, give
   the script a second `DOC` for the gate-two report (or read the pin from a single shared
   provenance file), and re-pin to the gate-two measurement commit. One invocation then measures
   both gates, which is what "the first gate's sweep is re-run with it" asks for.
   [VERIFIED: PASS — `bash scripts/proof-mode-adequacy-sweep.sh --json --pin f6076a096…` ran to
   completion, collected 42 records and reproduced gate one's aggregates exactly; the verbatim run
   without `--pin` exits 3]

8. **Commit a coverage baseline file and compare against it, not against a re-measurement.** The
   dataset is gitignored, so a regression check has nothing durable to diff. Commit a small
   per-fragment baseline (entries, outcome counts, non-zero escapes) and have the sweep fail when a
   swept fragment's closed-entry count falls below it. Seed it with the measured gate-one figures:
   Boolean 6 entries (4 by rules, 2 leaf), ModalBoolean 5 (5 by rules), ModalTemporalBoolean
   Perpetuity 8 (6 by rules, 2 leaf), 0 escapes anywhere.
   [VERIFIED: PASS — `/data` confirmed gitignored via `git check-ignore -v`
   (`.gitignore:112:/data`); the baseline figures above are from the `--pin` re-run, not from the
   report's prose]

9. **Use `noncomputable reprove` for every leaf-automation entry from the outset.** A probe that
   used `lclose` failed to compile as a plain `reprove` with
   `failed to compile definition … depends on 'tautologyDerivableFc'', which is 'noncomputable'`,
   and the modifier is the sanctioned route.
   [VERIFIED: FAIL — the first `succIndicatorAt` script was written as a plain `reprove` and the
   compile failed with that exact message; revised to: declare it
   `noncomputable reprove FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt as … := by
   lstep future using []; lclose`, the form `BimodalLib/Pairing.lean`'s `reproveAs` syntax and gate
   one's four leaf-automation entries already use]

10. **Do not plan a `linvariant` entry against the registered pool, and do not re-attempt
    `lprogress trans` on `leadsToTransRule` in the shape tried here.** `forwardInvariantRule`, the
    instance `linvariant` is, is not registered anywhere in `BimodalLib/Theorems/`, so `linvariant`
    has no registered home at all; file it as a missing-selection item. The `lprogress trans`
    attempt was refused by the tactic itself.
    [VERIFIED: FAIL — `lprogress trans using h2` on `leadsToTransRule` was refused with "the
    supplied first step has a different leads-to form than the goal"; revised to: file `lprogress`
    as needing either a different script shape (the `G`-scoped second premise must be unwrapped
    before the tactic sees it) or a registered leads-to statement in the tactic's own shape, and
    record the refusal as the measurement rather than claiming the family unexercised. The
    `forwardInvariantRule` absence was confirmed by grep over `BimodalLib/Theorems/`]

11. **Nothing is added under `FormalSystem/Examples/`.** The revised location clause supersedes the
    original description's `FormalSystem/Examples/ProofMode/Temporal.lean`, and
    `records/proof-mode.md`'s own Lanes table puts Evaluation work in `BimodalLib/ProofMode/`,
    `BimodalLib/Diagnostics/` and `docs/development/`.
    [No compiled gate applicable]

12. **Run `library-index.sh` in every phase that adds `reprove` rows.** `BimodalLib/INDEX.md`'s
    `## Second proofs` section is generated from those rows and currently reads 22; gate one's
    report records the same obligation.
    [No compiled gate applicable]

## Decisions

- **The report's length figures will be reported, not suppressed, on tier II entries — but labelled
  as packaging.** Suppressing them would hide the circularity rather than measure it; the honest
  move is to publish both aggregates and say which one answers an adequacy question.
- **The descent partition goes in a build invariant, not in the record schema.** The bidirectional
  field-set assertion in the sweep makes a schema change a doc change plus an exit-2 risk, and the
  description pins records to gate one's shape.
- **The `LinearityDerived` floor is met by crossing the fragment clause (Boolean), not the
  frame-class clause (Dense).** Dense-time rules belong to a record still in research; the Boolean
  rows additionally discharge a recorded gate-one gap.
- **No tableau-admitted entry enters the selection.** There is none in scope; this is reported as a
  measured absence rather than worked around by regenerating the pipeline.
- **The scripts were attempted before any selection was proposed.** Gate one's meta-finding is that
  a coverage survey done from rule names against entry shapes cannot tell an exercised rule from a
  plausible-sounding one, and that seven of eight such guesses were wrong. Fifteen attempted
  scripts replace that method here.

## Risks & Mitigations

- **Risk: the plan fixes a selection that looks rule-complete but measures packaging.** Mitigation:
  recommendation 1's two tiers plus recommendation 2's computed partition, so an ancestor entry
  cannot be silently counted as an adequacy result.
- **Risk: the re-pin silently relocates gate one's figures onto different code.** Mitigation: the
  `--pin` re-run above already measured gate one at the new head and found it identical, so the
  re-pin is recorded as a reproduction rather than asserted as harmless. The plan should repeat
  that run at its own measurement commit and record both aggregates.
- **Risk: a later rule change breaks a swept fragment and nobody notices, because the dataset is
  gitignored.** Mitigation: recommendation 8's committed baseline.
- **Risk: widening `bannedNamespace` rejects honest scripts.** Mitigation: measured in
  recommendation 3 against every probed script's actual constant set; the only exposure is
  `Propositional`, which is excluded from the widening.
- **Risk: the `luntil induction` / `lsince induction` pair ends up unexercised, leaving an M4
  done-when clause unmeasured.** `luntil induction h` *does* apply at `noBlockingTriple` and opens
  the two expected obligations, but both resist a propositional discharge. Mitigation: plan this
  entry with real budget and an explicit fallback to a recorded `not_closed` outcome with a failure
  class, which gate two's no-verdict form accepts.
- **Risk: territory collision with the dense/real-time rules record, which is in research on the
  same tree.** Its declared file scope is `FormalSystem/{Theorems,Automation}/ProofMode/Temporal{Dense,RTime}.lean`
  plus the shared aggregators, tests, guides and both ProofMode READMEs. Gate two's own writes are
  `BimodalLib/ProofMode/**`, `scripts/proof-mode-adequacy-sweep.sh`, `docs/development/`, and
  possibly `docs/reference/diagnostics.md`. The overlap is `FormalSystem/Automation/ProofMode/` only
  if gate two adds a rule; prefer naming a missing rule over adding one where the choice is open.

## Tactic Survey Results

Fifteen scripts were written against registered statements and elaborated under
`lake env lean` with the shared `.lake/build-guard.lock` held. Lengths come from
`#reprove_record` / `#compare_record`, in the gate's own unit (tactic invocations, derived from
syntax on both sides).

| Registered statement | Rule under test | Script | Hand | Ratio | Outcome | Distinct tactics |
|---|---|--:|--:|--:|---|---|
| `DiscreteUnfolding.unfoldForward` | `luntil expand` | **7** | 38 | 0.184 | closed by rules | `intro`, `lintro`, `luntil`, `lleft`, `lexact`, `lright` |
| `DiscreteUnfolding.z1Schema` | `linduction future` | **6** | 29 | 0.206 | closed by rules | `intro`, `lintro`, `linduction`, `lexact` |
| `TemporalDerived.sinceIntroRule` | `lsince intro` | 6 | 1 | 6.0 | closed by rules | `intro`, `lintro`, `lsince`, `lexact` |
| `LinearityDerived.tempLinearityPast` | `llinearity cases` (past) | 12 | 1 | 12.0 | closed by rules | `intro`, `lintro`, `lcases`, `llinearity`, `lleft`, `lright`, `lexact` |
| `TemporalDerived.untilIntroRule` | `luntil intro` | 6 | **0** | null | closed by rules | `intro`, `lintro`, `luntil`, `lexact` |
| `DiscreteUnfolding.untilContractRule` | `luntil contract` | 4 | **0** | null | closed by rules | `intro`, `lintro`, `luntil`, `lexact` |
| `DiscreteUnfolding.untilExpandRule` | `luntil expand` | 7 | **0** | null | closed by rules | `intro`, `lintro`, `luntil`, `lleft`, `lexact`, `lright` |
| `LinearityDerived.tempLinearity` | `llinearity cases` (future) | 12 | **0** | null | closed by rules | `intro`, `lintro`, `lcases`, `llinearity`, `lright`, `lleft`, `lexact` |
| `LinearityDerived.tempLinearityLegacy` | `llinearity cases` (future) | — | **0** | null | closed by rules | as above |
| `DerivedAxioms.linearUntilLegacy` | `llinearity cases` (untl) | — | — | — | closed by rules | as above |
| `DiscreteUnfolding.sinceExpandRule` | `lsince expand` | — | **0** | null | closed by rules | `intro`, `lintro`, `lsince`, `lleft`, `lexact`, `lright` |
| `DiscreteUnfolding.sinceContractRule` | `lsince contract` | — | — | — | closed by rules | `intro`, `lintro`, `lsince`, `lexact` |
| `DiscreteUnfolding.succIndicatorAt` | `lstep future` | — | — | — | closed with leaf automation (needs `noncomputable reprove`) | `intro`, `lstep`, `lclose` |
| `DiscreteUnfolding.noBlockingTriple` | `luntil induction` | — | — | — | **not closed** — rule applies and opens two obligations; neither is a propositional leaf | `intro`, `lintro`, `luntil`, `lclose` |
| `TemporalDerived.leadsToTransRule` | `lprogress trans` | — | — | — | **not closed** — "the supplied first step has a different leads-to form than the goal" | — |

Rows with `—` in a length column were elaborated for feasibility and citation only; lengths were
not emitted for them. The eight rows with figures were measured in one
`#reprove_record` / `#compare_record` run.

Rules exercised by at least one closing script: `intro`, `lintro`, `lexact`, `lcases`, `lleft`,
`lright`, `lclose`, `luntil intro`, `lsince intro`, `luntil contract`, `lsince contract`,
`luntil expand`, `lsince expand`, `llinearity cases` in its future, past and Until shapes,
`linduction future`, `lstep future`.

M4 rules **not yet given a measured home**: `linvariant` (no registered home —
`forwardInvariantRule` is unregistered), `lsince induction`, `llinearity cases` in its Since
shape (`DerivedAxioms.linearSince` is the only candidate and is an ancestor), `ltime_reflect`,
and the `lprogress` family (one attempt, refused).

## Missing-Rule and Missing-Selection List

Gate two owes this list as its own deliverable; this is the research-stage seed, each item either
carrying a proposed follow-up description or marked as implementation work.

1. **`linvariant` has no registered home.** `forwardInvariantRule` is not registered in
   `BimodalLib/Theorems/`. *Proposed description*: register `forwardInvariantRule` and its past
   mirror as library entries, or add a registered consequence provable by invariance, so the M4
   done-when clause "`linvariant` is expressed through that induction rule" is measurable against
   the library rather than only against the acceptance tests.
2. **`lprogress trans` refuses the registered leads-to shape.** Measured message: "the supplied
   first step has a different leads-to form than the goal". *Proposed description*: either a
   `lprogress trans` form that accepts a `G`-scoped second premise directly, or a documented script
   shape that unwraps it first. Failure class: missing tactic for a rule that exists.
3. **`luntil induction`'s obligations are not propositional leaves.** At `noBlockingTriple` the
   rule applies and opens the one-step premise now and under strict `G`; both need a temporal step.
   Implementation work for the sweep, not a missing rule — but it should be budgeted as such.
4. **`lleft` / `lright` still have no in-fragment home.** Carried forward from gate one's item 2
   and resolved only by crossing into `Boolean` (`orInlThm`, `orInrThm`). *Proposed description*:
   register a temporal statement with a constructively provable disjunction goal, so the pair has a
   home inside the temporal fragments.
5. **No temporal tableau-admitted entries exist.** *Proposed description*: a pipeline run at
   `--fragment TemporalBoolean`, so a later sweep can include generated entries whose reference
   proof is extracted rather than written, which the method says count toward coverage and the
   missing-rule list but not toward length.
6. **The descent blindness of `assert_no_reference_citation`.** Not a missing rule but a missing
   check; recommendation 2 is its brief.
7. **`ltime_reflect` has no entry that forces it.** `tempLinearityPast`'s reference proof uses
   `ofReflect`, but its script closes through `llinearity cases`'s past form without reflecting.
   *Proposed description*: a registered past-mirror statement whose only short route is whole-
   judgment reflection, or acceptance that `ltime_reflect` is exercised by the acceptance tests
   alone and recorded as such.

## Context Extension Recommendations

- **Topic**: circular second proofs — the ancestor relation between a registered statement and the
  proof-mode rule derived from it.
  **Gap**: `context/project/lean4/patterns/dependency-tracing.md` covers mechanically tracing
  declaration dependencies and why `#print axioms` cannot answer it, but nothing states the
  evaluation hazard: a "second proof" written through a tactic whose rule descends from the
  reference proof measures packaging, and a direct-constant citation check cannot see it.
  **Recommendation**: add a short section to `dependency-tracing.md` naming the hazard, the
  bounded-closure probe shape that detects it, and the rule that a citation check's reach must be
  stated wherever its verdict is quoted.
- **Topic**: a pinned-surface measurement script going stale as a routine consequence of adjacent
  work.
  **Gap**: `context/project/lean4/patterns/plan-authoring-gate-collisions.md` catalogues gate
  collisions for plan authoring; the staleness-pin collision — a measurement script that refuses to
  run because unrelated merged work moved its surface, so every dependent record must re-pin and
  re-measure before it can add anything — is not among them.
  **Recommendation**: add it as a named collision with the two obligations it implies (re-pin in
  the same phase; record the re-measurement as a reproduction or a regression).

## Appendix

### Commands and probes run

- `bash scripts/proof-mode-adequacy-sweep.sh` — exit 3, `STALE SWEEP`
- `bash scripts/proof-mode-adequacy-sweep.sh --json --pin f6076a09638150c409abe739a1c95dbc35e3013c`
  — 42 records, gate one reproduced
- `git check-ignore -v data/proof-mode-adequacy-sweep.jsonl` — `.gitignore:112:/data`
- `git log -1 --format=%H -- <the seven SURFACE members>` — `f6076a09638150c409abe739a1c95dbc35e3013c`
- Four `lake env lean` probes under `flock .lake/build-guard.lock`: a citation probe on a
  `llinearity cases` script; an eight-script feasibility and citation probe; the same eight wrapped
  in `#reprove_record` / `#compare_record`; a six-script probe of the remaining rule families
- Two `run_cmd` closure probes: per-statement descent over 198 `FormalSystem.Theorems.ProofMode`
  declarations, and the union closure (1221 constants) tested against all 154 in-scope entries
- A Python inventory resolving each `register_theorem` row to its declaring module and scanning the
  reference proof body for a tactic block with docstrings and comments stripped

### Files read

- `records/proof-mode.md` (M1–M5, Gates, Lanes, filed-record table), `records/theorem-library.md`
  (`## Evaluating the proof mode`, `## Diagnostics`)
- `docs/development/proof-mode-adequacy-perpetuity.md` (whole), `docs/user-guide/proof-mode/temporal.md`,
  `docs/user-guide/proof-mode/temporal-ztime.md`
- `scripts/proof-mode-adequacy-sweep.sh` (whole)
- `BimodalLib/ProofMode/{README.md,Complete.lean}`, `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`,
  `BimodalLib/ProofMode/Boolean/README.md`, `BimodalLib/Pairing.lean`, `BimodalLib/INDEX.md`
- `BimodalLib/Theorems/{TemporalBoolean/{Base,ZTime,Dense,RTime}.lean,ModalTemporalBoolean/Base.lean,Enumerated/Base.lean,Complete.lean}`
- `FormalSystem/Theorems/{LinearityDerived,TemporalDerived,ConnectDerived,DiscreteUnfolding}.lean` (relevant ranges),
  `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`,
  `FormalSystem/Automation/ProofMode/README.md`
- `Tests/BimodalTest/Automation/ProofMode/{TemporalTest,TemporalZTimeTest}.lean` (relevant ranges)
