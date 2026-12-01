# Research Report: Task #957

**Task**: 957 - proof_mode_transition_systems_tm_specifications
**Started**: 2026-11-30T16:12:00Z
**Completed**: 2026-11-30T16:58:00Z
**Effort**: ~45 minutes, research and writing only; no Lean build, probe or script run
**Dependencies**: `proof_mode_leads_to_invariance_library` (hard, landed before this dispatch — its
guide page and elaborator were read live rather than carried)
**Sources/Inputs**:

Rule surface (read live)
- `docs/user-guide/derivation-proof-mode.md`
- `docs/user-guide/proof-mode/{liveness,temporal,temporal-ztime,modal,modal-temporal-boolean}.md`
- `FormalSystem/Automation/ProofMode/{Liveness,Carrying}.lean`

Semantics and metalogic
- `FormalSystem/Semantics/{TruthClauses,Truth,TaskFrame,PartialHistory}.lean`
- `FormalSystem/Syntax/{Formula,Context}.lean`
- `FormalSystem/ProofSystem/Axioms.lean`
- `FormalSystem/Metalogic/StrongCompleteness.lean`
- `FormalSystem/Metalogic/Decidability/README.md`, `.../WitnessFamily/README.md`

Exchange contract
- `BimodalTools/README.md` ("Certificate re-verification protocol"), `lakefile.toml`
- `BimodalTools/{SentenceExport,CanonicalWire,EnrichedCountermodel}.lean`
- `~/Projects/ModelChecker/oracle/bimodal_logic/README.md` (sibling checkout, read-only)

Records and sources of record
- `records/proof-mode.md` (M10, M11, M14b, the dual-verification cross-cutting dimension)
- `research/NEW_DIRECTIONS.md` row PM-14
- `docs/user-guide/INTEGRATION.md`

External (secondary, web)
- Veil CAV 2025 paper, `verse-lab/veil`, its Reservoir listing, a Feb 2026 leanprover-community thread

**Artifacts**:
- `docs/development/proof-mode-transition-systems.md` (the task's named deliverable)
- `docs/development/README.md`, `docs/README.md` (one index row each)
- this report

**Standards**: report-format.md, subagent-return.md, status-markers.md, artifact-management.md
**Task Type**: formal
**Domains**: logic (primary), math (secondary — order/lattice structure of the frame constraints
and of the head-greatest progress family)
**Landing Target**: `docs/development/proof-mode-transition-systems.md`, written and indexed.

## Executive Summary

- **Recommended architecture**: present a transition system as a **finite TM theory in the
  derivation context at `FrameClass.ZTime`** — `DerivationTree .ZTime Γ σ` with `Γ` a finite list
  of `□△`-headed axioms and `σ` present-rooted — not as a constructed frame, and not in TM⁺.
- **The shape is forced, not chosen.** Four mechanical facts decide it: the carrying table has no
  `△` or `G'` source row, so only a `□`-headed axiom can cross a scope; `△φ` is definitionally
  `Hφ ∧ (φ ∧ Gφ)`, so one `lcases` yields both the present instance and the `G` half that carries
  into an `X` scope; `Context := List Formula` is finite, which is the *only* regime with
  completeness at `ZTime` (strong completeness there is machine-checked FALSE); and `ZTime` on
  `Formula` is the only place a decidable validity predicate and a certificate wire format exist.
- **The non-compactness witness at `ZTime` is itself a liveness configuration** —
  `{F p} ∪ {¬Xⁿ p}`, "eventually, but at no finite step" — so a liveness argument must come
  through a rule (induction or finite well-founded progress) and never from an open-ended theory.
  That single observation grounds the whole encoding.
- **Rule routes exist end to end** for safety (`linvariant weak future` + closed rewrite beneath
  `X` + `keeping` a `□` axiom into `G`) and liveness (`lleadsto of_imp`/`trans`/`cases` +
  `lprogress wf` over a head-greatest family). Four real gaps are named, the dominant one being
  the missing carrying row for present-inclusive facts.
- **Smallest worthwhile case study**: a three-state sequential handshake (`req → serving → done`,
  with a `done` self-loop for *Seriality*), nine axioms, one `linvariant weak` safety goal and one
  two-member `lprogress wf` liveness goal, plus a perturbed negative half that feeds the
  ModelChecker channel.
- **Division of labour is concrete and the channel already exists**: out goes the *consequence*
  as `target.premises`/`conclusions`/`time` in the `encodeFormula` tag format; back comes a
  `certificate` in the witness-family shape (`bx` + labelled bi-lassos), re-verified by
  `lake exe check_certificate` with no translation layer. A lasso's state atoms *are* a run, so a
  refutation returns a counterexample trace.
- **Veil: declined for now**, with a three-part revisit criterion. Its liveness surface is in flux
  on exactly the dimension this library would contribute to.

## Context & Scope

The dispatch asked for four things and one deliverable file: how a transition system is presented
as a TM theory or model; which proof-mode rules carry the safety and liveness arguments; what a
Veil integration would involve; and the division of labour with the ModelChecker, stated
concretely enough for `proof_mode_countermodels_for_unclosed_leaves` to follow it. The record's
own done-when adds a recommended architecture, a smallest first case study, and proposed
descriptions for the work that follows.

Constraints observed: no Lean was required and none was run; the deliverable path is outside
`specs/**`, so the no-task-reference and no-record-version rules apply to it (the follow-on items
are therefore *named* rather than numbered, and the initial draft was rejected by the write-time
hook until that was fixed). The hard dependency had landed, so the rule assessment was made
against live sources rather than carried from the dependency's own artifacts.

Out of scope and deliberately not done: no Lean declaration was added; no frame construction was
attempted; no case-study script was written or compiled; no Veil checkout was obtained.

## Domain Analysis

**Logic (primary).** The whole question is one of modal/temporal expressiveness and proof theory:
what `□` and `△` quantify over, what the present-inclusive operators buy that the strict ones
cannot, which proof-mode rules are stated over which interface, and what completeness and
decidability are available per frame class. Every decision in the report is a logic decision.

**Math (secondary, genuinely load-bearing twice).** First, the four frame constraints are
order-theoretic predicates over a bare relation — `Interpolates`, `Serial`, `Limit`, and a
`Saturation` stated as a directed-family intersection condition — and the finite-state argument
for *Saturation* is exactly the observation that a directed family of nonempty subsets of a finite
set has nonempty intersection. Second, `lprogress wf`'s family is a finite lattice ranking given
head-greatest, so the "strictly lower" relation is literally list-tail membership and needs no
index arithmetic or decidable order. Both were checked against the definitions rather than
assumed from the names.

**Physics: not applicable.** The keyword overlap ("transition system", "orbit") is superficial;
nothing in the task concerns dynamical-systems formalization, and no physics context was loaded.

**Routing decision**: executed directly as a two-domain task rather than delegated, since the
math content is a pair of small lemmas inside a logic argument rather than a separable research
question.

## Findings

### Logic findings

1. **`□` is universal over histories at a fixed time; `△` is universal over times in one
   history.** `BoxClause` (`FormalSystem/Semantics/TruthClauses.lean:252`) is
   `∀ σ : WorldHistory F, T M σ t φ` with no accessibility restriction. So "holds of the
   transition structure" is `□△φ` — every run, every point — and `□△φ` is also the untagged
   universal modality (`Truth.box_always_iff`).
2. **The carrying table has eleven rows and no present-inclusive or `△` source.**
   `FormalSystem/Automation/ProofMode/Carrying.lean:82`'s `carryRules` sources are exactly
   `allFuture`, `allPast`, `box`, `diamond`, `stab`, `dstab`. `□` reaches `G`, `H`, `△` and `□`;
   `G` reaches `G` and (at `ZTime`) `X`. Nothing reaches an `X` target from `□` directly, and the
   guide states that limit explicitly.
3. **`△φ` is definitionally `Hφ ∧ (φ ∧ Gφ)` and `lcases` decomposes it.** This closes the loop:
   `□△ψ` → `lmodal_use` → `△ψ` → `lcases` → the present instance *and* a `G`-headed fact that
   carries into `X` by `Discrete.stepKeep`. A `□△`-headed axiom therefore reaches every position
   a safety or liveness obligation needs; no other axiom shape does.
4. **Strong completeness at `ZTime` is machine-checked FALSE.**
   `FormalSystem/Metalogic/StrongCompleteness.lean:61` plus
   `FormalSystem/Metalogic/DiscreteNonCompactness.lean` (`archWitness`, `notCompactZTime`,
   `notStrongCompletenessZTime`, sorry-free at `[propext, Classical.choice, Quot.sound]`). Only
   weak completeness and its finite-context corollary survive. Since `Context := List Formula`
   (`FormalSystem/Syntax/Context.lean:60`), the proof mode is always inside that regime — but an
   infinite-state encoding would not be.
5. **The witness set is a liveness configuration.** `{F p} ∪ {¬Xⁿ p : n ∈ ℕ}` is "eventually `p`,
   at no finite step". The non-compactness of `ZTime` and the unreachability of unbounded liveness
   from a premise family are the same fact. Hence liveness must enter through a rule.
6. **`ZTime` is categorical (durations ≅ `ℤ`, `Semantics.intIso`) and `WorldHistory` is a total
   task-respecting assignment** (`PartialHistory.respects_task`,
   `FormalSystem/Semantics/PartialHistory.lean:169,486`). With the task relation at duration `n`
   the `n`-fold composite of `→`, a history *is* a bi-infinite run. The correspondence is exact.
7. **`ZTime` on `Formula` is the only place the tooling exists.**
   `Compression.decidableValidZTime` holds only at `ZTime`, only for `Formula`, only with empty
   premises, and is not choice-free; the tableau's full biconditional is unestablished and its
   declarations were retired as vacuous; and `RaySummary/README.md`'s verdict is that no decision
   procedure for `PlusValidZTime` is reachable. This settles TM over TM⁺.
8. **The initial condition cannot be an axiom.** There is no object-language constant for a
   distinguished time and `ZTime`'s durations are a group with no definable origin, so an initial
   condition is a present-point antecedent and the specification is present-rooted
   (`init → G'safe`, `req ↝ goal`). This is *why* the present-inclusive library is the enabling
   dependency rather than a convenience: the strict operators make the standard present-speaking
   TLA/UNITY rules outright false.
9. **Fairness is a single finite formula.** `□(enabled ↝ taken)` is weak fairness and is
   consumable by `lleadsto trans`. Strong fairness is expressible
   (`□△(G'F'enabled → G'F'taken)`) but no rule consumes it in that shape.
10. **Four gaps in the rule set**: no carrying row for `G'`/`△` facts (the dominant friction);
    no `□`-into-`X` row; no rule consuming strong fairness; no leads-to-to-always-eventually
    composition. None blocks the proposed case study.

### Math findings

1. **Three of the four regularity constraints are cheap at `ZTime` for a finite state set, and
   the fourth is a real obligation on the input.** *Compositionality* holds by construction when
   `R w n u` is defined as the `n`-fold composite (the biconditional at
   `FormalSystem/Semantics/TaskFrame.lean:807`). *Limit* (`:450`) is immediate over `ℤ`: `x = 1`
   forces `|y| < 1`, so `y = 0`, and `R w 0` is the identity by construction. *Saturation*
   (`:695`) asks a directed family of nonempty fibers and segments to meet; over a finite state
   set every member is a nonempty subset of a finite set, finite sub-intersections are nonempty by
   directedness, and the full intersection equals one of them. *Seriality* (`:776`) is the real
   constraint: `∀ w x, 0 ≤ x → (∃ u, R w x u) ∧ (∃ v, R v x w)` — **both directions**, so the
   transition relation must be total *and* co-total, and a deadlock or source state needs a
   stutter self-loop plus a fairness axiom excluding it.
   [These four arguments are derivations from the definitions as read; **none is
   machine-checked**, which is precisely why a frame-construction follow-on item is proposed.]
2. **`lprogress wf`'s head-greatest family is why the rule needs no order decidability.**
   "Strictly lower than the head" is literally the tail, the empty family is `⊥` whose leads-to is
   closed, and the induction is metalevel over the family. For a finite transition system the
   ranking by distance-to-goal *is* the list, descending — a direct fit rather than an encoding.

### Cross-domain synthesis

The logic and the math meet at one point and it is the architecture: **finiteness is doing all the
work, on both sides, for different reasons that happen to coincide.** On the logic side finiteness
of the context is what makes `ZTime` complete at all, strong completeness there being refuted. On
the math side finiteness of the state set is what makes *Saturation* free and what makes the
progress ranking a plain list. Neither reason implies the other, and each on its own would
recommend starting finite; together they make it the only defensible first target. The same
coincidence explains the second-order recommendation to decline a Veil frontend: Veil's relational
language has to be ground-instantiated to reach TM at all, and grounding is affordable exactly
where TM contributes least.

A second meeting point, smaller but decision-relevant: the semantic correspondence (a history is
a bi-infinite run) and the certificate format (a labelled bi-lasso decodes to a bi-infinite
`ℤ → Finset Formula`) are the *same* object seen from the two sides. That is why the returned
countermodel needs no translation layer to be read as a counterexample trace, and it is the
substance of the division of labour rather than a convenient coincidence of formats.

## Decisions

1. **Theory presentation, not frame construction**, for the verification route — a semantic proof
   is not a derivation and produces nothing the ModelChecker channel consumes. The frame
   construction is retained as the *adequacy* half and proposed as its own item.
2. **TM at `FrameClass.ZTime`; not TM⁺.** TM⁺ buys `⊡` and loses the decision procedure, the
   certificate conditions and the whole ModelChecker channel.
3. **Axioms are `□△`-headed.** Decided on the carrying table, not on taste: it is the only head
   that reaches every obligation position.
4. **Finite-state systems only, for the first two rounds.** Decided on the `ZTime`
   strong-completeness refutation plus the *Saturation* argument.
5. **Specifications are present-rooted** (`init → G'safe`, `req ↝ goal`), since no object-language
   constant names a distinguished time.
6. **The first case study is the three-state handshake**, deterministic and fairness-free, chosen
   as the smallest instance exercising the entire route including a two-member head-greatest
   `lprogress wf` family — and carrying a perturbed negative half as the channel's first input.
7. **A Veil frontend is declined now**, with a stated three-part revisit criterion rather than an
   open "later".
8. **Four follow-on items proposed, named not numbered** (frame-construction lemma; handshake case
   study; carrying row for the present-inclusive always; transition-system export path), with the
   case study depending on nothing so it can run first.
9. **Regularity arguments are marked as not machine-checked** in the deliverable rather than
   presented as results. This is the one place the report could have overclaimed and deliberately
   does not.

## Recommendations

Priority order, each with its reason.

1. **Build the handshake case study first** (`lean4`). It depends on nothing, it converts every
   predicted script in this report into a measured one, and its invocation counts are directly
   comparable with the two adequacy gates. Highest information per hour of the four items.
2. **Then the frame-construction lemma** (`lean4`). Until it lands, the theory presentation's
   semantic adequacy is a conjecture — four arguments from definitions, none checked. It is also
   the item most likely to surface a surprise, since *Seriality* in both directions is a stronger
   demand than a transition system normally meets.
3. **Then the transition-system export path** (`lean4`), using the case study's negative half as
   its test input. This is the contract `proof_mode_countermodels_for_unclosed_leaves` consumes,
   and the report's "Division of labour" section states it in enough detail to implement against
   without re-deriving it.
4. **Decide the carrying row for the present-inclusive always** (`lean4`), either adding rows with
   tests or recording a reasoned refusal. Lowest urgency, highest leverage on script length if the
   mode is adopted for this work.
5. **Do not open Veil work**, and re-measure against the stated criterion rather than revisiting
   on impression. If someone does want a cheap probe, the one worthwhile action is to read the
   pre-release branch's own liveness examples and temporal-checker guide directly, which is what
   the secondary sources could not settle.
6. **Re-measure the four gaps after the second case study, not before.** Predicting which gap
   dominates is exactly the error the memory record about name-shape rule-coverage surveys warns
   against; the gaps here were read off the carrying table and the guide pages, but their relative
   cost has not been measured and the report says so.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| The *Seriality* both-directions demand is harder to satisfy than argued, making the frame construction expensive or impossible for a natural class of systems | The frame-construction item is scoped to a *total and co-total* relation explicitly, so the obligation is in its signature rather than discovered mid-proof; the stutter-self-loop repair is named in the report |
| The regularity arguments are wrong somewhere and the theory does not mean the transition system | They are marked not-machine-checked in the deliverable and the first item exists to discharge them; nothing downstream cites them as established |
| The predicted case-study scripts do not compile as described (a missing rule, an unexpected scope refusal) | The case study is scoped to *record* a failing leaf rather than to succeed unconditionally, so a refusal is a result rather than a blocker; the four named gaps are the likeliest sources |
| The `ModelChecker` wire shape drifts | `BimodalTools/README.md` is the stated single authority for the contract on both sides and the field names are an export contract; the report points at it rather than restating the schema as its own |
| Veil's liveness surface stabilizes sooner than expected and the decline looks premature | The revisit criterion is stated as three checkable conditions, so revisiting is cheap and does not need this report rewritten |
| Scope creep into building a Veil frontend because the interface sketch exists | The sketch is explicitly labelled as not-a-proposal, and the report states that no Veil item is proposed |

## Context Extension Recommendations

- A short context file on **what each frame class buys and costs** (completeness strength,
  decidability, certificate availability, categoricity) would have saved most of this
  dispatch's metalogic reading. The facts are spread across `ProofSystem/Axioms.lean`,
  `Metalogic/StrongCompleteness.lean` and two decidability READMEs, and any task choosing a frame
  class needs all four at once.
- The carrying table is consulted by several proof-mode tasks and is currently discoverable only
  by reading `Carrying.lean`. A one-page context pointer naming the eleven rows and, importantly,
  the **absent** sources would make a class of encoding mistakes unreachable.

## Appendix

**Issue log**: two entries recorded during the dispatch (`records` under the task directory's
`issues.jsonl`) — one win (the hard dependency landed first, so the rule inventory was read live
rather than carried) and one minor issue (the absent `△`/`G'` carrying source, discovered by
reading the table rather than predicted, which constrained the encoding).

**One procedural note**: the deliverable's first write was blocked by the
no-task-references write-time hook, because the follow-on items were numbered "task 1 … task 4".
They are named instead. The hook behaved correctly and the block was the intended one.
